#!/usr/bin/env bash

# Projeto — Investigação de áudio no PipeWire
# Autor — Gabriel Diniz
# Licença — MIT
# Diagnóstico de áudio somente por consultas.

set -euo pipefail
export LC_ALL=C

falhar() {
    printf 'ERRO: %s\n' "$1" >&2
    exit 1
}

validar_id() {
    # Canonicaliza o número para impedir que o pw-cli interprete zeros iniciais como octal.
    [[ "$id_no" =~ ^0*([1-9][0-9]{0,9})$ ]] ||
        falhar 'Identificador inválido. Informe um ID decimal entre 1 e 4294967294.'
    id_no=${BASH_REMATCH[1]}
    (( id_no <= 4294967294 )) ||
        falhar 'Identificador inválido. Informe um ID decimal entre 1 e 4294967294.'
}

consultar_pw_cli() {
    local saida
    local erro_cli=$'(^|\n)(Error:|remote [0-9]+: error )'

    # O pw-cli pode imprimir um erro mesmo quando o comando retorna zero.
    if ! saida=$(pw-cli "$@" 2>&1) || [[ -z "$saida" || "$saida" =~ $erro_cli ]]; then
        [[ -z "$saida" ]] || printf '%s\n' "$saida" >&2
        return 1
    fi
    printf '%s\n' "$saida"
}

(( $# <= 1 )) || falhar 'Uso: diagnosticar-audio.sh [ID]'

if (( $# == 1 )); then
    id_no=$1
    validar_id
fi

for comando in date uname wpctl pw-cli; do
    command -v "$comando" >/dev/null 2>&1 ||
        falhar "Comando $comando não encontrado."
done

printf '%s\n' 'Diagnóstico de áudio no PipeWire'
printf '\n%s\n' 'Data e hora da execução'
date '+%Y-%m-%d %H:%M:%S %z' || falhar 'Não foi possível consultar a data.'

printf '\n%s\n' 'Versão do kernel'
uname -r || falhar 'Não foi possível consultar a versão do kernel.'

printf '\n%s\n' 'Versão do PipeWire'
pw-cli --version || falhar 'Não foi possível consultar a versão do PipeWire.'

printf '\n%s\n' 'Dispositivos e fluxos de áudio'
wpctl status || falhar 'Não foi possível listar o áudio. Verifique a sessão do PipeWire e do WirePlumber.'

printf '\n%s\n' 'Volume da saída padrão'
if ! wpctl get-volume @DEFAULT_AUDIO_SINK@; then
    printf '%s\n' 'AVISO: não foi possível consultar o volume da saída padrão.' >&2
fi

if (( $# == 0 )); then
    printf '\n%s' 'Informe o ID do nó de áudio: ' >&2
    IFS= read -r id_no || falhar 'Nenhum ID recebido.'
    validar_id
fi

informacoes=$(consultar_pw_cli info "$id_no") ||
    falhar "Não foi possível consultar o nó de ID $id_no."
tipo_no=$'(^|\n)[[:blank:]]*type:[[:blank:]]+PipeWire:Interface:Node(/[0-9]+)?[[:blank:]]*($|\n)'
[[ "$informacoes" =~ $tipo_no ]] || falhar "O objeto de ID $id_no não é um nó do PipeWire."

printf '\nInformações do nó %s\n%s\n' "$id_no" "$informacoes"
printf '\n%s\n' 'Parâmetros internos (Props)'
parametros=$(consultar_pw_cli enum-params "$id_no" Props) ||
    falhar "Não foi possível consultar os parâmetros Props do nó de ID $id_no."
[[ "$parametros" == *Spa:Pod:Object:Param:Props* ]] ||
    falhar "O nó de ID $id_no não retornou parâmetros Props."
printf '%s\n' "$parametros"

printf '\n%s\n' 'Diagnóstico concluído. Nenhuma configuração foi modificada.'
