#!/usr/bin/env bash

# Projeto — Investigação de áudio no PipeWire
# Autor — Gabriel Diniz
# Licença — MIT
# Restauração do ganho escalar de um fluxo de reprodução.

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

consultar_fluxo() {
    local estado
    estado=$(pw-dump -N "$id_no") || falhar "O pw-dump falhou ao consultar o ID $id_no."
    [[ -n "$estado" ]] || falhar "O PipeWire não retornou o objeto de ID $id_no."

    # Lê identidade e o parâmetro escalar na mesma consulta, sem confundir volumes por canal.
    # O limite do serial numérico evita comparação com perda de precisão em versões antigas do jq.
    jq -ers --argjson id "$id_no" '
        if length == 1 and (.[0] | type == "array") then .[0]
        else error("A consulta do PipeWire retornou um formato inesperado.") end
        | [.[] | select(.id == $id)]
        | if length == 1 then .[0] else error("O ID selecionado não identifica um objeto único.") end
        | if .type == "PipeWire:Interface:Node" and .info.props["media.class"] == "Stream/Output/Audio"
          then .info else error("O objeto não é um fluxo de reprodução de áudio.") end
        | .props as $props
        | ($props["object.serial"]
           | if type == "number" and . > 0 and . <= 9007199254740991 and floor == . then tostring
             elif type == "string" then . else "" end
          ) as $serial
        | if ($serial | test("\\A[1-9][0-9]*\\z")) then .
          else error("Não foi possível identificar o serial do fluxo.") end
        | [.params.Props[]? | select(type == "object" and has("volume")) | .volume] as $volumes
        | if ($volumes | length) == 1 and ($volumes[0] | type == "number" and isfinite and . >= 0)
          then ($volumes[0] + 0) as $ganho
          | (if $ganho < 1 then "atenuado" elif $ganho == 1 then "unitario" else "superior" end) as $nivel
          | [
              $serial, ($ganho | tostring), $nivel,
              ($props["application.name"] // "indisponível" | @json),
              ($props["node.name"] // "indisponível" | @json),
              ($props["media.name"] // "indisponível" | @json)
            ] | join("\t")
          else error("Não foi possível identificar um único ganho escalar válido em Props.volume.") end
    ' <<< "$estado"
}

(( $# <= 1 )) || falhar 'Uso: restaurar-ganho.sh [ID]'

if (( $# == 1 )); then
    id_no=$1
    validar_id
fi

for comando in wpctl pw-dump jq pw-cli; do
    command -v "$comando" >/dev/null 2>&1 ||
        falhar "Comando $comando não encontrado."
done

printf '%s\n' 'Restauração do ganho escalar no PipeWire'
if (( $# == 0 )); then
    wpctl status || falhar 'Não foi possível listar o áudio. Verifique a sessão do PipeWire e do WirePlumber.'
    printf '\n%s' 'Informe o ID do fluxo de reprodução afetado: ' >&2
    IFS= read -r id_no || falhar 'Nenhum ID recebido.'
    validar_id
fi

dados=$(consultar_fluxo) || falhar "Não foi possível consultar o fluxo de ID $id_no."
IFS=$'\t' read -r serial_inicial ganho_inicial nivel_inicial aplicacao nome midia <<< "$dados"

printf '\nFluxo de reprodução (ID %s, serial %s)\n' "$id_no" "$serial_inicial"
printf 'Aplicação: %s\nNome do nó: %s\nMídia: %s\n' "$aplicacao" "$nome" "$midia"
printf 'Ganho escalar atual: %s\n' "$ganho_inicial"

if [[ "$nivel_inicial" != atenuado ]]; then
    printf '%s\n' 'O ganho já é igual ou superior ao ganho unitário. Nenhuma alteração realizada.'
    exit 0
fi

printf '\n%s\n' \
    'Ganho escalar pretendido: 1.0' \
    'Confira se o fluxo pertence ao aplicativo afetado. A atenuação pode ser intencional.' \
    'Reduza preventivamente o volume da saída usada pelo aplicativo. Pause a reprodução, se possível.'
printf '%s' 'Digite RESTAURAR para confirmar: ' >&2
if ! IFS= read -r confirmacao || [[ "$confirmacao" != RESTAURAR ]]; then
    printf '%s\n' 'Operação cancelada. Nenhuma alteração realizada.'
    exit 0
fi

dados=$(consultar_fluxo) || falhar 'Não foi possível revalidar o fluxo antes da alteração.'
IFS=$'\t' read -r serial_atual ganho_atual nivel_atual _ <<< "$dados"
[[ "$serial_atual" == "$serial_inicial" ]] ||
    falhar 'O serial do fluxo mudou. Identifique novamente o fluxo de reprodução.'
if [[ "$nivel_atual" != atenuado ]]; then
    printf '%s\n' 'O ganho agora é igual ou superior ao ganho unitário. Nenhuma alteração realizada.'
    exit 0
fi
[[ "$ganho_atual" == "$ganho_inicial" ]] ||
    falhar 'O ganho escalar mudou desde a consulta inicial. Execute novamente.'

# O pw-cli endereça a escrita pelo ID. O serial é revalidado em torno da escrita.
# O pw-cli pode imprimir um erro mesmo quando o comando retorna zero.
erro_cli=$'(^|\n)(Error:|remote [0-9]+: error )'
if ! saida=$(pw-cli set-param "$id_no" Props '{ volume: 1.0 }' 2>&1) || [[ "$saida" =~ $erro_cli ]]; then
    [[ -z "$saida" ]] || printf '%s\n' "$saida" >&2
    falhar 'Falha durante a restauração do ganho escalar.'
fi

dados=$(consultar_fluxo) || falhar 'Não foi possível verificar o resultado após a tentativa de restauração.'
IFS=$'\t' read -r serial_final ganho_final nivel_final _ <<< "$dados"
[[ "$serial_final" == "$serial_inicial" ]] ||
    falhar 'O serial do fluxo mudou após a tentativa de restauração. O resultado não pôde ser confirmado.'
[[ "$nivel_final" == unitario ]] ||
    falhar "O ganho unitário não foi confirmado. Ganho observado: $ganho_final."

printf '\nGanho escalar anterior: %s\nGanho escalar posterior: %s\n' "$ganho_inicial" "$ganho_final"
printf '%s\n' 'Restauração confirmada no parâmetro Props.volume. Realize um teste de reprodução sonora.'
