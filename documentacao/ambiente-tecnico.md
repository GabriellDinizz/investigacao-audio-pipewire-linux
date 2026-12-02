# Ambiente técnico

## 1. Identificação da investigação

- Data: 01/12/2026.
- Plataforma: Linux nativo.
- Tipo de equipamento: notebook.

## 2. Hardware

| Componente | Identificação |
|---|---|
| Fabricante | Positivo Tecnologia |
| Modelo | R58256AI-15 |
| BIOS | V1.09.X |
| Controlador de áudio | AMD HD Audio |
| Codec | Conexant CX11970 |
| Identificador do codec | 0x14f120d0 |
| Identificador do subsistema | 0x278212c2 |

## 3. Sistema operacional

| Componente | Versão |
|---|---|
| Distribuição | Ubuntu 26.04.1 LTS |
| Kernel | 7.0.0-44-generic |
| Driver de áudio | snd_hda_intel |
| Módulo do codec | snd_hda_codec_conexant |

## 4. Serviços e aplicações

| Componente | Versão |
|---|---|
| PipeWire | 1.6.2 |
| WirePlumber | 0.5.13 |
| Google Chrome | 158.0.8127.107 |
| ChatGPT | 26.1111.71025 |

## 5. Arquitetura de áudio

O ALSA oferece a interface com os dispositivos de áudio no Linux. O PipeWire gerencia e processa os fluxos multimídia. O WirePlumber gerencia as sessões e aplica políticas de áudio. O serviço `pipewire-pulse` oferece compatibilidade com clientes PulseAudio.

## 6. Comandos de identificação

Consultas de versão usadas no ambiente investigado.

```bash
uname -r
pipewire --version
wireplumber --version
google-chrome --version
dpkg-query -W chatgpt
```

Consultas de dispositivos, fluxos e controles no mesmo ambiente.

```bash
aplay -l
wpctl status
amixer -c 1 scontents
cat /proc/asound/card1/codec#0
```

Os índices ALSA `1` (placa) e `0` (codec) correspondem à máquina investigada. Para consultar outro ambiente, identifique o índice da placa com `aplay -l` e consulte os arquivos `codec#*` disponíveis no diretório da placa em `/proc/asound/`.

## 7. Privacidade

As evidências públicas contêm extratos selecionados de parâmetros de áudio. Os códigos do codec e do subsistema indicam o modelo do hardware. Os IDs numéricos dos nós são temporários e correspondem à sessão investigada. Registros de auditoria do computador ficam fora do repositório.
