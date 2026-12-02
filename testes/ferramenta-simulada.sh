#!/usr/bin/env bash

set -euo pipefail

falhar_chamada() {
    printf 'Chamada não prevista na simulação: %s %s\n' "${0##*/}" "$*" >&2
    printf '%s %s\n' "${0##*/}" "$*" >> "$DIRETORIO_SIMULADO/chamadas-inesperadas"
    exit 99
}

mostrar_no() {
    local classe='Stream/Output/Audio' tipo='PipeWire:Interface:Node'
    local serial=133701 ganho=0.003906 consultas=0 estado=running

    if [[ -f "$DIRETORIO_SIMULADO/consultas" ]]; then
        read -r consultas < "$DIRETORIO_SIMULADO/consultas"
    fi
    consultas=$((consultas + 1))
    printf '%s\n' "$consultas" > "$DIRETORIO_SIMULADO/consultas"

    case "$CENARIO_SIMULADO" in
        consulta_falha)
            printf 'Falha simulada na consulta do nó.\n' >&2
            exit 1
            ;;
        consulta_vazia)
            printf '[]\n'
            return
            ;;
        consulta_invalida)
            printf 'Saída inválida simulada.\n'
            return
            ;;
        consulta_duplicada)
            printf '[]\n[]\n'
            return
            ;;
        saida) classe='Audio/Sink' ;;
        captura) classe='Stream/Input/Audio' ;;
        objeto_incompativel) tipo='PipeWire:Interface:Device' ;;
        ganho_unitario) ganho=1.000000 ;;
        ganho_superior) ganho=1.500000 ;;
        ganho_alterado)
            if (( consultas > 1 )); then ganho=0.55; fi
            ;;
        ganho_normalizado)
            if (( consultas > 1 )); then ganho=1.000000; fi
            ;;
        serial_alterado)
            if (( consultas > 1 )); then serial=133702; fi
            ;;
        estado_alterado)
            if (( consultas > 1 )); then estado=idle; fi
            ;;
    esac

    if [[ -f "$DIRETORIO_SIMULADO/ganho" ]]; then
        case "$CENARIO_SIMULADO" in
            validacao_falha)
                printf 'Falha simulada na consulta posterior.\n' >&2
                exit 1
                ;;
            serial_trocado_apos_escrita) serial=133702 ;;
        esac
        read -r ganho < "$DIRETORIO_SIMULADO/ganho"
    fi

    printf '[{"id":42,"type":"%s","version":3,"info":{"state":"%s",' "$tipo" "$estado"
    printf '"props":{"object.id":42,"media.class":"%s","node.name":"Aplicação simulada"' "$classe"
    case "$CENARIO_SIMULADO" in
        serial_ausente) ;;
        serial_malformado) printf ',"object.serial":"%s\\n"' "$serial" ;;
        *) printf ',"object.serial":%s' "$serial" ;;
    esac
    printf '},"params":{"Props":[{"mute":false,"channelVolumes":[1.0,1.0]'
    if [[ "$CENARIO_SIMULADO" != ganho_ausente ]]; then
        printf ',"volume":%s' "$ganho"
    fi
    printf '}'
    if [[ "$CENARIO_SIMULADO" == ganho_ambiguo ]]; then
        printf ',{"volume":0.5}'
    fi
    printf ']}}}]\n'
}

case "${0##*/}" in
    wpctl)
        case "$*" in
            status)
                if [[ "$CENARIO_SIMULADO" == status_falha ]]; then
                    printf 'Falha simulada na listagem.\n' >&2
                    exit 1
                fi
                printf 'Áudio simulado\n  Saídas\n  Fluxos\n    42. Aplicação simulada\n'
                ;;
            'get-volume @DEFAULT_AUDIO_SINK@')
                if [[ "$CENARIO_SIMULADO" == volume_padrao_indisponivel ]]; then
                    printf 'Saída padrão indisponível na simulação.\n' >&2
                    exit 1
                fi
                printf 'Volume: 0.30\n'
                ;;
            *) falhar_chamada "$@" ;;
        esac
        ;;
    pw-dump)
        if [[ $# == 2 && $1 == -N && $2 == 42 ]]; then
            mostrar_no
        else
            falhar_chamada "$@"
        fi
        ;;
    pw-cli)
        case "$*" in
            --version) printf 'Versão simulada do PipeWire\n' ;;
            'info 42')
                if [[ "$CENARIO_SIMULADO" == info_falha ]]; then
                    printf 'Falha simulada na consulta do objeto.\n' >&2
                    exit 1
                fi
                printf '  id: 42\n  type: PipeWire:Interface:Node/3\n'
                printf '  properties:\n    object.serial = "133701"\n    media.class = "Stream/Output/Audio"\n'
                ;;
            'enum-params 42 Props')
                case "$CENARIO_SIMULADO" in
                    props_falha)
                        printf 'Falha simulada na leitura de Props.\n' >&2
                        exit 1
                        ;;
                    props_status_zero)
                        printf 'Error: "enum-params: unknown global 42"\n' >&2
                        ;;
                    props_ausentes)
                        printf 'Sem parâmetros de áudio neste nó.\n'
                        exit 0
                        ;;
                esac
                printf '  Object: size 32, type Spa:Pod:Object:Param:Props, id Spa:Enum:ParamId:Props\n'
                printf '    Prop: key Spa:Pod:Object:Param:Props:volume (65539), flags 00000000\n'
                printf '      Float 0.003906\n'
                ;;
            'set-param 42 Props { volume: 1.0 }')
                [[ $# == 4 && "$4" == '{ volume: 1.0 }' ]] || falhar_chamada "$@"
                printf '%s\n' "$*" >> "$DIRETORIO_SIMULADO/escritas"
                [[ -f "$DIRETORIO_SIMULADO/consultas" && $(< "$DIRETORIO_SIMULADO/consultas") == 2 ]] \
                    || falhar_chamada "$@"
                case "$CENARIO_SIMULADO" in
                    restauracao_falha)
                        printf 'Falha simulada na escrita.\n' >&2
                        exit 1
                        ;;
                    restauracao_status_zero)
                        printf 'remote 0: error id:42 seq:7 res:-1 (Operation not permitted): falha simulada\n' >&2
                        exit 0
                        ;;
                    escrita_ignorada) printf '0.003906\n' > "$DIRETORIO_SIMULADO/ganho" ;;
                    *) printf '1.000000\n' > "$DIRETORIO_SIMULADO/ganho" ;;
                esac
                ;;
            *) falhar_chamada "$@" ;;
        esac
        ;;
    *) falhar_chamada "$@" ;;
esac
