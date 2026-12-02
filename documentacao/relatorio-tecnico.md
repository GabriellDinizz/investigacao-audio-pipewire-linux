# Relatório técnico — Investigação de áudio no PipeWire

- **Autor** — Gabriel Diniz
- **Data da investigação** — 01/12/2026
- **Categoria** — Diagnóstico de falhas em Linux
- **Classificação** — Falha funcional de áudio
- **Situação** — Recuperação validada. Causa raiz indeterminada.

---

## 1. Resumo executivo

Este relatório apresenta uma investigação técnica sobre uma anomalia de reprodução sonora identificada em um computador utilizando Ubuntu Linux.

O problema manifestava-se como uma redução significativa do volume de áudio no Google Chrome, mesmo quando os controles convencionais indicavam níveis normais.

Após uma investigação envolvendo hardware, drivers, serviços de áudio e parâmetros internos dos fluxos de reprodução, identificou-se uma atenuação anormal no parâmetro `Props.volume` do PipeWire.

A restauração desse parâmetro recuperou o volume de reprodução do Chrome no ambiente investigado.

## 2. Descrição do problema

Os principais sintomas observados foram:

- Volume extremamente baixo no Google Chrome.
- Controles convencionais indicando níveis normais de volume.
- Aumento do volume global insuficiente para solucionar o problema.
- Reprodução sonora normal no Mozilla Firefox.
- Reprodução normal em aplicações locais de vídeo.

Inicialmente, considerou-se a possibilidade de uma falha generalizada no sistema de áudio.

## 3. Ambiente da investigação

| Componente | Especificação |
|---|---|
| Fabricante | Positivo Tecnologia |
| Modelo | R58256AI-15 |
| Sistema operacional | Ubuntu 26.04.1 LTS |
| Kernel | 7.0.0-44-generic |
| PipeWire | 1.6.2 |
| WirePlumber | 0.5.13 |
| Google Chrome | 158.0.8127.107 |
| Aplicação ChatGPT | 26.1111.71025 |
| Codec de áudio | Conexant CX11970 |
| Driver | snd_hda_intel |

## 4. Hipóteses iniciais

Foram consideradas as seguintes possibilidades:

| Hipótese | Resultado |
|---|---|
| Defeito nos alto-falantes | Não sustentado como causa do sintoma |
| Configuração incorreta do ALSA | Não identificada como causa imediata |
| Limitação do volume global | Insuficiente para explicar o problema |
| Problema no perfil do Chrome | Testado sem resolução |
| Interferência de extensões | Testado sem resolução |
| Falha nos parâmetros do fluxo de áudio | Anomalia confirmada |
| Falha na restauração automática do ganho | Hipótese não confirmada |

## 5. Investigação inicial

### 5.1. Aumento do volume global

Durante o diagnóstico original, o nível da saída padrão foi aumentado para 150% e 200% com `wpctl set-volume`, e para 150% com `pactl set-sink-volume`. Nenhum desses ajustes eliminou a anomalia. O [procedimento de recuperação](solucao-e-validacao.md) usa a redução preventiva do volume da saída.

### 5.2. Investigação do hardware

Os dispositivos foram identificados com `aplay -l`. Os controles da placa foram inspecionados com `alsamixer -c 1` e `amixer -c 1 scontents`, e o codec foi consultado em `/proc/asound/card1/codec#0`. Os controles principais de reprodução encontravam-se em níveis máximos durante a inspeção. Os índices da placa e do codec correspondem ao [ambiente investigado](ambiente-tecnico.md).

### 5.3. Teste dos canais de áudio

O comando `speaker-test -D default -c 2 -t wav -l 2` confirmou a reprodução sonora nos canais esquerdo e direito.

Uma tentativa de acesso direto ao dispositivo ALSA retornou um erro de dispositivo ocupado, pois o PipeWire estava utilizando o recurso.

### 5.4. Investigação do Google Chrome

Foram realizados testes utilizando:

- Navegação anônima.
- Perfil temporário.
- Desativação de extensões.
- Reinstalação do navegador.

O perfil temporário foi iniciado com `google-chrome --user-data-dir=/tmp/chrome-teste-audio --disable-extensions`. O problema persistiu nos testes acima.

## 6. Isolamento da falha

A comparação entre aplicações representou um ponto decisivo na investigação.

Enquanto o Google Chrome apresentava volume extremamente baixo, o Mozilla Firefox e aplicações locais reproduziam áudio normalmente.

Esse comportamento direcionou a análise para os fluxos individuais de reprodução, reduzindo a probabilidade de uma falha generalizada do hardware.

## 7. Inspeção dos fluxos do PipeWire

As consultas com `wpctl status`, `pactl list sink-inputs` e `pavucontrol` mostraram níveis aparentemente normais. A investigação avançou para os parâmetros internos dos nós com `pw-cli enum-params`. Os IDs nos registros correspondem à sessão original.

### 7.1. Google Chrome antes da intervenção

No nó 98, `Props.volume` estava em 0,003906. Os dois valores de `channelVolumes` estavam em 1,000000, com `mute` em `false`. Veja o [extrato da consulta](../evidencias/chrome-antes.txt).

### 7.2. Mozilla Firefox como referência

No nó 69, `Props.volume` estava em 1,000000, assim como os valores de `channelVolumes`. Veja o [extrato da referência](../evidencias/firefox-referencia.txt).

## 8. Análise quantitativa

O ganho escalar identificado no Chrome correspondia a aproximadamente 0,3906% do ganho unitário.

A razão linear de amplitude era de cerca de 1/256 em relação ao ganho unitário. O cálculo em decibéis produziu aproximadamente −48,16 dB, conforme a [análise do ganho escalar](diagnostico.md#8-análise-matemática). O valor se refere ao parâmetro do fluxo. A recuperação sonora foi avaliada por observação audível.

## 9. Intervenção corretiva

O volume da saída padrão foi reduzido para 30% antes de restaurar `Props.volume` no fluxo de reprodução do Chrome. A intervenção manual foi realizada sem privilégios administrativos. Os comandos executados constam no [registro da intervenção](../evidencias/chrome-depois.txt).

## 10. Validação

A consulta executada após a intervenção registrou `Props.volume` em 1,000000 e o volume do Google Chrome apresentou recuperação audível.

| Indicador | Antes | Depois |
|---|---:|---:|
| Ganho escalar | 0,003906 | 1,000000 |
| Ganho relativo em decibéis | ≈ −48,16 dB | 0 dB |
| Reprodução sonora | Anormalmente baixa | Normal |

## 11. Teste posterior com microfone

Após a recuperação do áudio, foi realizada uma nova utilização do microfone durante uma conversa com o ChatGPT.

O [extrato posterior](../evidencias/teste-microfone.txt) registra o ganho escalar em 1,000000. A anomalia não voltou a ocorrer nas condições do teste. A relação causal com o uso do microfone e a hipótese de *audio ducking* seguem sem confirmação.

## 12. Classificação técnica

- Tipo: falha funcional de reprodução sonora.
- Componente observado: fluxo de áudio no PipeWire.
- Anomalia: atenuação inesperada do ganho escalar.
- Causa imediata: identificada.
- Causa raiz: não determinada.
- Mitigação: validada experimentalmente.
- Reprodução controlada da falha: não confirmada.

Uma possível falha de gerenciamento ou restauração do estado de ganho permanece como hipótese de investigação.

## 13. Limitações

A investigação foi realizada em um único ambiente computacional.

Os identificadores numéricos dos nós do PipeWire são dinâmicos e podem mudar entre execuções.

O [procedimento de recuperação](solucao-e-validacao.md) inclui a identificação do fluxo afetado e a redução preventiva do volume da saída usada pela aplicação.

A persistência da recuperação após recriação do fluxo ou reinício da sessão permanece em aberto.

## 14. Conclusão

A investigação demonstrou que uma aplicação pode apresentar reprodução sonora anormalmente baixa mesmo quando os controles convencionais de volume indicam níveis normais.

A inspeção dos parâmetros internos do PipeWire permitiu identificar uma atenuação de aproximadamente 48,16 dB no ganho escalar do fluxo do Google Chrome.

A restauração do parâmetro recuperou o áudio, demonstrando a importância da investigação por camadas, da comparação entre aplicações e da validação experimental.

A causa desencadeadora permanece aberta para investigações futuras.
