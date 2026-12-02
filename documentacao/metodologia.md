# Metodologia de investigação

## 1. Abordagem metodológica

A investigação foi conduzida em etapas, com formulação de hipóteses, isolamento de variáveis, coleta de evidências e validação experimental.

O objetivo foi identificar a origem da anomalia sem realizar modificações indiscriminadas no sistema operacional.

## 2. Investigação por camadas

A análise foi organizada nas seguintes camadas:

| Camada | Elementos investigados |
|---|---|
| Hardware | Alto-falantes, codec e canais de áudio |
| Kernel | Drivers e reconhecimento dos dispositivos |
| ALSA | Controles de reprodução e dispositivos |
| PipeWire | Nós, fluxos e parâmetros internos |
| WirePlumber | Gerenciamento de sessões e políticas |
| Aplicação | Google Chrome, Firefox e perfis de usuário |

## 3. Ciclo de investigação

1. Identificação do sintoma.
2. Formulação de hipóteses.
3. Coleta de informações.
4. Execução de testes.
5. Análise dos resultados.
6. Revisão das hipóteses.
7. Isolamento da variável associada à falha.
8. Aplicação da intervenção corretiva.
9. Validação dos resultados.
10. Documentação das evidências.

## 4. Análise comparativa

O Mozilla Firefox foi utilizado como referência funcional durante a investigação.

A comparação entre aplicações permitiu identificar diferenças nos parâmetros internos dos respectivos fluxos de áudio, direcionando a análise para o ganho escalar.

## 5. Ferramentas utilizadas

| Ferramenta | Finalidade |
|---|---|
| `aplay` | Identificação dos dispositivos ALSA |
| `alsamixer` | Inspeção dos controles de áudio |
| `amixer` | Consulta dos parâmetros ALSA |
| `speaker-test` | Teste de reprodução por canal |
| `wpctl` | Inspeção e controle dos objetos de áudio |
| `pactl` | Inspeção da interface compatível com PulseAudio |
| `pavucontrol` | Monitoramento gráfico dos fluxos |
| `pw-cli` | Inspeção e alteração dos parâmetros do PipeWire |

## 6. Controle de riscos

Durante a investigação, foram considerados os seguintes princípios:

- Priorizar comandos de inspeção.
- Evitar modificações permanentes sem evidências suficientes.
- Reduzir o volume da saída usada pela aplicação antes da restauração do ganho.
- Identificar corretamente os fluxos antes de modificá-los.
- Registrar intervenções e seus respectivos resultados.
- Evitar a exposição de informações pessoais nos registros públicos.

## 7. Critérios de validação

A recuperação foi considerada bem-sucedida quando os seguintes critérios foram atendidos:

- Normalização do parâmetro de ganho escalar.
- Recuperação audível do volume do Chrome.
- Confirmação dos valores por meio de nova inspeção.

O uso posterior do microfone foi uma verificação funcional separada. A falha não voltou a ocorrer durante esse teste, nas condições registradas.

## 8. Rigor técnico

A metodologia diferencia três conceitos fundamentais:

A causa imediata foi o ganho escalar atenuado no fluxo de reprodução do Chrome. A restauração do ganho recuperou a reprodução audível e foi validada como mitigação. O evento ou mecanismo que produziu a atenuação permanece indeterminado.

## 9. Limitações experimentais

Os resultados foram obtidos em um único computador.

Não foram realizadas medições acústicas com instrumentos calibrados.

A reprodução controlada da anomalia original não foi confirmada.

Os [registros publicados](../README.md#8-evidências) contêm extratos organizados das observações originais.
