#!/usr/bin/env bash
# Roda a checagem rápida e os testes automatizados do projeto Godot 4.7+ (Linux/macOS).
#
# Exemplos:
#   ./Testar.sh
#   ./Testar.sh smoke --fotos ~/fotos
#   ./Testar.sh todos --fotos ~/fotos
#
# Sai com 0 (tudo certo), 1 (falha) ou 2 (uso inválido / Godot não encontrado).

set -u

raiz=$(dirname "$(readlink -f "$0")")
projeto=$(basename "$raiz" | tr -c 'a-zA-Z0-9_-' '_')

achar_godot() {
	if [[ -n "${GODOT_BIN:-}" && -x "$GODOT_BIN" ]]; then
		echo "$GODOT_BIN"
		return 0
	fi
	if command -v godot >/dev/null 2>&1; then
		command -v godot
		return 0
	fi
	local cand
	cand=$(find "$HOME/Applications/godot" -maxdepth 2 -type f -name 'Godot_v4.*_linux*' 2>/dev/null | sort -r | head -n 1)
	if [[ -n "$cand" && -x "$cand" ]]; then
		echo "$cand"
		return 0
	fi
	echo "Godot 4 não encontrado (defina GODOT_BIN, coloque godot no PATH ou em ~/Applications/godot)." >&2
	return 1
}

pedidos_brutos=()
fotos=""
while (($#)); do
	case "$1" in
		-h | --help)
			sed -n '2,8p' "$0" | sed -E 's/^# ?//'
			exit 0
			;;
		--fotos)
			fotos=${2:-}
			shift 2
			;;
		--fotos=*)
			fotos=${1#--fotos=}
			shift
			;;
		-*)
			echo "Opção desconhecida: $1" >&2
			exit 2
			;;
		*)
			IFS=',' read -ra partes <<<"$1"
			pedidos_brutos+=("${partes[@]}")
			shift
			;;
	esac
done

pasta="${TMPDIR:-/tmp}/${projeto}_testes"
mkdir -p "$pasta"
fotos_arg=()
if [[ -n "$fotos" ]]; then
	fotos=$(realpath -m -- "$fotos")
	mkdir -p "$fotos"
	fotos_arg=("--shots=$fotos")
fi

# --- Modos do projeto (adicione os modos específicos deste jogo aqui) ---
argumentos_do_modo() {
	case "$1" in
		smoke) argumentos=(--headless --path . -- --smoke-test) ;;
		# save) argumentos=(--headless --path . -- --save-test) ;;
		# map) argumentos=(--path . -- --map-test "${fotos_arg[@]}") ;;
		*) return 1 ;;
	esac
}
lista_todos=(smoke)

pedidos=()
for parte in "${pedidos_brutos[@]}"; do
	nome=$(echo "$parte" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')
	[[ -z "$nome" ]] && continue
	if [[ "$nome" == "todos" ]]; then
		pedidos+=("${lista_todos[@]}")
	elif argumentos_do_modo "$nome"; then
		pedidos+=("$nome")
	else
		echo "Modo desconhecido: $nome" >&2
		exit 2
	fi
done

godot=$(achar_godot) || exit 2
cd "$raiz" || exit 2

if [[ -t 1 ]]; then
	verde=$'\e[32m' vermelho=$'\e[31m' amarelo=$'\e[33m' cinza=$'\e[90m' normal=$'\e[0m'
else
	verde="" vermelho="" amarelo="" cinza="" normal=""
fi

rodar_modo() {
	local nome=$1
	shift
	local saida="$pasta/$nome.txt" erros="$pasta/$nome.erros.txt"
	local inicio=$SECONDS codigo=0
	"$godot" "$@" >"$saida" 2>"$erros" || codigo=$?
	local segundos=$((SECONDS - inicio))
	local texto
	texto=$(cat "$saida" "$erros" | sed -E 's/\x1b\[[0-9;]*m//g')
	local erros_script falhas
	erros_script=$(grep -oE 'SCRIPT ERROR|Parse Error' <<<"$texto" | wc -l)
	falhas=$(grep -oF '[FALHOU]' <<<"$texto" | wc -l)
	local cor=$verde palavra="ok" ok=0
	if ((codigo != 0 || erros_script != 0 || falhas != 0)); then
		cor=$vermelho palavra="FALHOU" ok=1
	fi
	printf '%s%-12s %-7s %4d s | saída %d | erros script %d | falhas %d%s\n' \
		"$cor" "$nome" "$palavra" "$segundos" "$codigo" "$erros_script" "$falhas" "$normal"
	if ((ok != 0)); then
		grep -E 'SCRIPT ERROR|Parse Error|\[FALHOU\]|^[[:space:]]+at: ' <<<"$texto" |
			sed -E 's/^[[:space:]]+//; s/^/             /' | sed "s/^/$amarelo/; s/\$/$normal/"
		echo "${cinza}             saída completa: $saida$normal"
	fi
	return $ok
}

echo "${cinza}Godot: $godot$normal"
if [[ ! -f "$raiz/.godot/global_script_class_cache.cfg" ]]; then
	echo "${cinza}Atualizando cache de classes (--import)...$normal"
	"$godot" --headless --path . --import >/dev/null 2>&1 || exit 1
fi

tudo_certo=0
rodar_modo rapido --headless --path . --quit-after 30 || tudo_certo=1
rodar_modo ferramentas --headless --path . -- --check-tools || tudo_certo=1
for nome in "${pedidos[@]}"; do
	argumentos_do_modo "$nome"
	rodar_modo "$nome" "${argumentos[@]}" || tudo_certo=1
done

if ((tudo_certo == 0)); then
	echo "${verde}Tudo certo.$normal"
	exit 0
fi
echo "${vermelho}Alguma coisa falhou (veja acima).$normal"
exit 1
