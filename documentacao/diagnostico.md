# Diagnóstico técnico

## 1. Caracterização da anomalia

O Google Chrome apresentava um volume de reprodução significativamente inferior ao de outras aplicações, mesmo quando os controles convencionais indicavam níveis normais.

## 2. Arquitetura investigada

O caminho investigado da reprodução sonora atravessa as seguintes camadas.

```text
Aplicação
    ↓
Interface de áudio
    ↓
PipeWire
    ↓
ALSA e driver do kernel
    ↓
Codec de áudio
    ↓
Alto-falantes
```

O WirePlumber atua no gerenciamento das sessões e das políticas dos objetos de áudio do PipeWire.

## 3. Isolamento das hipóteses

| Hipótese | Evidência observada | Resultado |
|---|---|---|
| Defeito generalizado nos alto-falantes | Firefox reproduzia normalmente | Não sustentada |
| Volume global insuficiente | Aumento do volume não resolveu | Não sustentada |
| Configuração do perfil do Chrome | Perfil temporário testado | Não sustentada |
| Interferência de extensões | Extensões desativadas | Não sustentada |
| Instalação incorreta do navegador | Reinstalação sem resolução | Não sustentada |
| Atenuação interna do fluxo | Ganho escalar anormal identificado | Confirmada |

## 4. Inspeção dos fluxos

Inicialmente, foram consultados os controles de áudio com os comandos abaixo.

```bash
wpctl status
pactl list sink-inputs
pavucontrol
```

Essas ferramentas não evidenciaram diretamente o valor anormal do ganho escalar responsável pelo sintoma.

A análise foi aprofundada com `pw-cli`.

## 5. Identificação dos nós

Os IDs dos nós de reprodução na sessão investigada foram registrados abaixo.

| Aplicação | Identificador |
|---|---:|
| Google Chrome | 98 |
| Mozilla Firefox | 69 |

Esses IDs são temporários. Em uma nova sessão, consulte `wpctl status` com a aplicação em reprodução para identificar o ID atual.

## 6. Inspeção dos parâmetros internos

Os extratos de [Chrome](../evidencias/chrome-antes.txt) e [Firefox](../evidencias/firefox-referencia.txt) registram os comandos executados. Para consultar os parâmetros em outra sessão, substitua `ID_DO_NO` no exemplo pelo ID atual.

```bash
pw-cli enum-params ID_DO_NO Props
```

O [script de diagnóstico](../README.md#diagnóstico) reúne a listagem e a inspeção em uma execução.

## 7. Comparação dos parâmetros

| Parâmetro | Chrome | Firefox |
|---|---:|---:|
| `volume` | 0,003906 | 1,000000 |
| `channelVolumes`, esquerdo | 1,000000 | 1,000000 |
| `channelVolumes`, direito | 1,000000 | 1,000000 |
| `softVolumes`, esquerdo | 1,000000 | 1,000000 |
| `softVolumes`, direito | 1,000000 | 1,000000 |
| `mute` | `false` | `false` |
| `softMute` | `false` | `false` |

A diferença observada estava em `Props.volume`, o ganho escalar do fluxo. O ganho por canal (`channelVolumes`) e o ganho por canal aplicado em software (`softVolumes`) permaneciam unitários.

## 8. Análise matemática

O valor identificado correspondia a aproximadamente 0,3906% do ganho unitário.

Para um fator linear de amplitude, o ganho em decibéis é `20 × log₁₀(ganho)`. Com o valor exibido de 0,003906, o cálculo produz cerca de −48,165 dB, reportados neste estudo como aproximadamente −48,16 dB. Trata-se de um cálculo sobre o parâmetro do fluxo, com a precisão do valor exibido.

## 9. Hipótese de atenuação acumulativa

O valor registrado está próximo de 0,25 elevado à quarta potência.

```text
1,00000000 → 0,25000000 → 0,06250000 → 0,01562500 → 0,00390625
```

A sequência é uma hipótese matemática. O registro contém uma medição antes da intervenção, sem observações das etapas intermediárias.

## 10. Hipótese de audio ducking

*Audio ducking* é uma redução temporária do volume de um fluxo de áudio para priorizar outro sinal, como uma comunicação por voz.

Uma eventual falha na restauração do ganho após essa redução poderia produzir um comportamento semelhante ao observado.

A hipótese permanece sem confirmação experimental. No [teste posterior com microfone](../evidencias/teste-microfone.txt), a anomalia não voltou a ocorrer nas condições registradas.

## 11. Classificação do diagnóstico

- Categoria: falha funcional.
- Subsistema: reprodução de áudio.
- Escopo observado: fluxo do Google Chrome.
- Condição anormal: ganho escalar excessivamente reduzido.
- Causa imediata: confirmada experimentalmente.
- Causa raiz: indeterminada.
- Reprodutibilidade: não estabelecida.

## 12. Conclusão

A investigação identificou uma condição anormal no parâmetro de ganho escalar do fluxo de áudio do Google Chrome.

A recuperação após a alteração desse parâmetro confirmou sua relação direta com o sintoma.

Entretanto, não foi determinado qual componente ou evento provocou originalmente a alteração do ganho.
