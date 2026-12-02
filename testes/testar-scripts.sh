#!/usr/bin/env bash

set -euo pipefail

raiz=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
pasta=$(mktemp -d)
trap 'rm -rf -- "$pasta"' EXIT
bin="$pasta/bin"
mkdir -- "$bin" "$pasta/runtime"

# Cada processo usa um PATH restrito às ferramentas simuladas e aos utilitários locais.
for comando in bash jq date uname; do
    caminho=$(type -P "$comando") || {
        printf 'ERRO: dependência dos testes ausente: %s.\n' "$comando" >&2
        exit 1
    }
    ln -s -- "$caminho" "$bin/$comando"
done
for comando in wpctl pw-cli pw-dump; do
    ln -s -- "$raiz/testes/ferramenta-simulada.sh" "$bin/$comando"
done
for ausente in jq pw-cli; do
    mkdir -- "$pasta/bin-sem-$ausente"
    for caminho in "$bin"/*; do
        if [[ "${caminho##*/}" != "$ausente" ]]; then
            ln -s -- "$caminho" "$pasta/bin-sem-$ausente/${caminho##*/}"
        fi
    done
done
tempo_limite=$(type -P timeout) || {
    printf 'ERRO: dependência dos testes ausente: timeout.\n' >&2
    exit 1
}

aprovados=0
reprovados=0

executar() {
    local descricao=$1 programa=$2 cenario=$3 entrada=$4
    local resultado_esperado=$5 trecho_esperado=$6 escritas_esperadas=$7
    shift 7

    local pasta_caso="$pasta/caso-$((aprovados + reprovados + 1))"
    local caminho_bin="$bin" saida codigo=0
    local -a escritas=()
    mkdir -- "$pasta_caso"
    printf '%s' "$entrada" > "$pasta_caso/entrada"
    if [[ "$cenario" == sem-* ]]; then
        caminho_bin="$pasta/bin-$cenario"
    fi

    saida=$(env -i \
        PATH="$caminho_bin" LC_ALL=C \
        XDG_RUNTIME_DIR="$pasta/runtime" PIPEWIRE_RUNTIME_DIR="$pasta/runtime" \
        PIPEWIRE_REMOTE=pipewire-simulado PULSE_SERVER="unix:$pasta/runtime/pulseaudio" \
        DIRETORIO_SIMULADO="$pasta_caso" CENARIO_SIMULADO="$cenario" \
        "$tempo_limite" 10s "$raiz/scripts/$programa.sh" "$@" \
        < "$pasta_caso/entrada" 2>&1) || codigo=$?
    if [[ -f "$pasta_caso/escritas" ]]; then
        mapfile -t escritas < "$pasta_caso/escritas"
    fi

    local resultado=erro
    if (( codigo == 0 )); then
        resultado=sucesso
    elif (( codigo >= 124 )); then
        resultado=interrompido
    fi

    if [[ "$resultado" == "$resultado_esperado" && "$saida" == *"$trecho_esperado"* \
          && ! -e "$pasta_caso/chamadas-inesperadas" ]] \
          && (( ${#escritas[@]} == escritas_esperadas )); then
        aprovados=$((aprovados + 1))
        printf 'APROVADO — %s\n' "$descricao"
    else
        reprovados=$((reprovados + 1))
        printf 'REPROVADO — %s\n' "$descricao"
        printf '  Esperado: %s; %s escrita(s); trecho «%s».\n' \
            "$resultado_esperado" "$escritas_esperadas" "$trecho_esperado"
        printf '  Observado: código %s; %s escrita(s).\n%s\n' "$codigo" "${#escritas[@]}" "$saida"
        if [[ -f "$pasta_caso/chamadas-inesperadas" ]]; then
            printf '  Chamadas inesperadas:\n'
            cat -- "$pasta_caso/chamadas-inesperadas"
        fi
    fi
}

printf 'Diagnóstico simulado\n'
executar 'identificador por argumento e leitura de Props' diagnosticar-audio normal '' \
    sucesso 'Float 0.003906' 0 42
executar 'identificador informado via entrada padrão' diagnosticar-audio normal $'42\n' \
    sucesso 'Float 0.003906' 0
executar 'listagem e identificador decimal com zeros à esquerda' diagnosticar-audio normal '' \
    sucesso 'Saídas' 0 00042
executar 'identificador inválido' diagnosticar-audio normal '' erro 'inválido' 0 all
executar 'dependência pw-cli ausente' diagnosticar-audio sem-pw-cli '' erro 'Comando pw-cli não encontrado' 0 42
executar 'falha na listagem' diagnosticar-audio status_falha $'42\n' erro 'Não foi possível listar' 0
executar 'saída padrão indisponível' diagnosticar-audio volume_padrao_indisponivel '' \
    sucesso 'AVISO: não foi possível consultar o volume da saída padrão' 0 42
executar 'falha ao consultar o objeto' diagnosticar-audio info_falha '' \
    erro 'Não foi possível consultar o nó' 0 42
executar 'falha ao enumerar Props' diagnosticar-audio props_falha '' \
    erro 'Não foi possível consultar os parâmetros Props' 0 42
executar 'erro na enumeração com código zero' diagnosticar-audio props_status_zero '' \
    erro 'Não foi possível consultar os parâmetros Props' 0 42
executar 'nó sem parâmetros Props retornados' diagnosticar-audio props_ausentes '' \
    erro 'não retornou parâmetros Props' 0 42

printf '\nRestauração simulada\n'
executar 'confirmação e verificação do ganho' restaurar-ganho normal $'RESTAURAR\n' \
    sucesso 'Restauração confirmada' 1 42
executar 'identificador solicitado e confirmação' restaurar-ganho normal $'42\nRESTAURAR\n' \
    sucesso 'Restauração confirmada' 1
executar 'identificador não numérico' restaurar-ganho normal '' erro 'inválido' 0 all
executar 'identificador negativo' restaurar-ganho normal '' erro 'inválido' 0 -1
executar 'identificador fora do intervalo' restaurar-ganho normal '' erro 'inválido' 0 4294967296
executar 'identificador reservado pelo PipeWire' restaurar-ganho normal '' erro 'inválido' 0 4294967295
executar 'dependência jq ausente' restaurar-ganho sem-jq '' erro 'Comando jq não encontrado' 0 42
executar 'confirmação diferente de RESTAURAR' restaurar-ganho normal $'restaurar\n' \
    sucesso 'cancelada' 0 42
executar 'confirmação com espaços adicionais' restaurar-ganho normal $' RESTAURAR\n' \
    sucesso 'cancelada' 0 42
executar 'fim da entrada sem confirmação' restaurar-ganho normal '' sucesso 'cancelada' 0 42
executar 'ganho unitário' restaurar-ganho ganho_unitario '' sucesso 'Nenhuma alteração' 0 42
executar 'ganho acima da unidade' restaurar-ganho ganho_superior '' sucesso 'Nenhuma alteração' 0 42
executar 'falha na consulta inicial' restaurar-ganho consulta_falha '' erro 'pw-dump falhou ao consultar' 0 42
executar 'nó não encontrado' restaurar-ganho consulta_vazia '' erro 'não identifica um objeto único' 0 42
executar 'consulta em formato inválido' restaurar-ganho consulta_invalida '' erro 'ERRO' 0 42
executar 'consulta com duas respostas JSON' restaurar-ganho consulta_duplicada '' erro 'ERRO' 0 42
executar 'dispositivo de saída incompatível' restaurar-ganho saida '' erro 'não é um fluxo de reprodução' 0 42
executar 'fluxo de captura incompatível' restaurar-ganho captura '' erro 'não é um fluxo de reprodução' 0 42
executar 'objeto que não é nó' restaurar-ganho objeto_incompativel '' erro 'não é um fluxo de reprodução' 0 42
executar 'serial ausente' restaurar-ganho serial_ausente '' erro 'Não foi possível identificar o serial' 0 42
executar 'serial malformado' restaurar-ganho serial_malformado '' erro 'Não foi possível identificar o serial' 0 42
executar 'ganho escalar ausente com volumes de canal presentes' restaurar-ganho ganho_ausente '' \
    erro 'identificar um único ganho escalar válido' 0 42
executar 'ganho escalar ambíguo' restaurar-ganho ganho_ambiguo '' erro 'identificar um único ganho escalar válido' 0 42
executar 'ganho mudou antes da escrita' restaurar-ganho ganho_alterado $'RESTAURAR\n' \
    erro 'ganho escalar mudou desde a consulta inicial' 0 42
executar 'ganho voltou à unidade antes da escrita' restaurar-ganho ganho_normalizado $'RESTAURAR\n' \
    sucesso 'ganho agora é igual ou superior ao ganho unitário' 0 42
executar 'ID reutilizado antes da escrita' restaurar-ganho serial_alterado $'RESTAURAR\n' \
    erro 'serial do fluxo mudou. Identifique novamente' 0 42
executar 'mudança de estado com o mesmo serial e ganho' restaurar-ganho estado_alterado $'RESTAURAR\n' \
    sucesso 'Restauração confirmada' 1 42
executar 'falha no comando de restauração' restaurar-ganho restauracao_falha $'RESTAURAR\n' \
    erro 'Falha durante a restauração do ganho escalar' 1 42
executar 'erro de restauração com código zero' restaurar-ganho restauracao_status_zero $'RESTAURAR\n' \
    erro 'Falha durante a restauração do ganho escalar' 1 42
executar 'escrita concluída sem atingir o ganho unitário' restaurar-ganho escrita_ignorada $'RESTAURAR\n' \
    erro 'ganho unitário não foi confirmado' 1 42
executar 'falha de consulta após a escrita' restaurar-ganho validacao_falha $'RESTAURAR\n' \
    erro 'Não foi possível verificar o resultado após a tentativa de restauração' 1 42
executar 'ID reutilizado após a escrita' restaurar-ganho serial_trocado_apos_escrita $'RESTAURAR\n' \
    erro 'serial do fluxo mudou após a tentativa de restauração' 1 42

printf '\nResultado: %s aprovado(s), %s reprovado(s).\n' "$aprovados" "$reprovados"
(( reprovados == 0 ))
