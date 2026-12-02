# Investigação de atenuação anormal de áudio no PipeWire — Linux

![Linux](https://img.shields.io/badge/Linux-Ubuntu-orange)
![PipeWire](https://img.shields.io/badge/PipeWire-1.6.2-blue)
![WirePlumber](https://img.shields.io/badge/WirePlumber-0.5.13-blue)
![Licença](https://img.shields.io/badge/Licença-MIT-green)

## 1. Sobre o projeto

Este repositório documenta uma investigação técnica realizada em 1º de dezembro de 2026, envolvendo um problema de volume extremamente baixo no Google Chrome em um ambiente Ubuntu Linux.

Apesar de os controles convencionais de volume indicarem valores normais, o navegador apresentava uma intensidade sonora significativamente inferior à de outras aplicações.

A investigação identificou uma atenuação anormal no parâmetro de ganho escalar de um fluxo de áudio gerenciado pelo PipeWire.

## 2. Objetivos

- Investigar a origem da falha.
- Isolar possíveis problemas de hardware e software.
- Analisar os fluxos de áudio do PipeWire.
- Identificar o parâmetro responsável pela atenuação.
- Aplicar e validar uma solução.
- Documentar evidências e procedimentos técnicos.
- Desenvolver ferramentas de diagnóstico e recuperação em Bash.

## 3. Ambiente técnico

| Componente | Especificação |
|---|---|
| Fabricante | Positivo Tecnologia |
| Modelo | R58256AI-15 |
| Sistema operacional | Ubuntu 26.04.1 LTS |
| Kernel | 7.0.0-44-generic |
| PipeWire | 1.6.2 |
| WirePlumber | 0.5.13 |
| Google Chrome | 158.0.8127.107 |
| Codec de áudio | Conexant CX11970 |
| Driver | snd_hda_intel |

## 4. Problema identificado

Durante a investigação, foram encontrados os seguintes valores no parâmetro `Props.volume`:

| Aplicação | Ganho escalar |
|---|---:|
| Google Chrome antes da intervenção | 0,003906 |
| Mozilla Firefox (referência) | 1,000000 |
| Google Chrome após a intervenção | 1,000000 |

O valor no fluxo do Google Chrome correspondia a aproximadamente 0,39% do ganho unitário, ou cerca de −48,16 dB em relação a esse ganho. O cálculo refere-se à amplitude do sinal, sem medição acústica dos alto-falantes.

Os volumes individuais dos canais permaneciam em 1,000000. Os controles convencionais consultados durante a investigação indicavam níveis aparentemente normais.

## 5. Solução aplicada

A restauração do ganho escalar diretamente no fluxo afetado permitiu recuperar o volume normal do navegador.

Ferramentas utilizadas:

- ALSA
- PipeWire
- WirePlumber
- `pw-cli`
- `wpctl`
- `pactl`
- `pavucontrol`
- Bash

A recuperação foi validada por meio de inspeção dos parâmetros do fluxo e de testes de reprodução sonora.

## 6. Classificação da falha

- Categoria: falha funcional de áudio.
- Camada afetada: gerenciamento de fluxos de áudio.
- Sintoma: volume anormalmente baixo no Chrome.
- Causa imediata: ganho escalar atenuado no fluxo de reprodução.
- Causa raiz: indeterminada. A hipótese de *audio ducking* segue sem confirmação experimental.
- Mitigação: recuperação audível após restaurar o ganho escalar a 1,0 no fluxo afetado.

## 7. Documentação

- [Relatório técnico](documentacao/relatorio-tecnico.md)
- [Metodologia de investigação](documentacao/metodologia.md)
- [Ambiente técnico](documentacao/ambiente-tecnico.md)
- [Diagnóstico](documentacao/diagnostico.md)
- [Solução e validação](documentacao/solucao-e-validacao.md)

## 8. Evidências

- [Google Chrome antes da intervenção](evidencias/chrome-antes.txt)
- [Mozilla Firefox como referência](evidencias/firefox-referencia.txt)
- [Google Chrome após a intervenção](evidencias/chrome-depois.txt)
- [Teste posterior de utilização do microfone](evidencias/teste-microfone.txt)

## 9. Ferramentas de automação

Execute os comandos na raiz do repositório, como usuário da sessão de áudio. Inicie a reprodução no aplicativo para que o fluxo apareça na listagem.

### Diagnóstico

```bash
./scripts/diagnosticar-audio.sh
```

Requer Bash, `date`, `uname`, `wpctl` e `pw-cli`. O diagnóstico é somente leitura. O script lista os dispositivos e fluxos, consulta o volume da saída padrão quando disponível e exibe os parâmetros internos do nó selecionado. Para informar o ID diretamente, use `./scripts/diagnosticar-audio.sh ID_DO_NO`, substituindo `ID_DO_NO` pelo número exibido na listagem.

### Restauração

```bash
./scripts/restaurar-ganho.sh
```

Requer Bash, `wpctl`, `pw-dump`, `jq` e `pw-cli`. Identifique o fluxo da aplicação em reprodução e reduza preventivamente o volume da saída usada por ela. Informe o ID quando o script solicitar ou use `./scripts/restaurar-ganho.sh ID_DO_NO` com o número atual. Confira a aplicação e o ganho apresentados e digite `RESTAURAR` somente quando quiser aplicar ganho unitário a esse fluxo.

O script aceita apenas fluxos de reprodução de áudio (`Stream/Output/Audio`) e encerra sem alterar ganhos iguais ou superiores a 1,0. Ele confere a classe, o serial do objeto e o ganho antes da gravação, e volta a consultar o nó para verificar o resultado. Consulte as [limitações do procedimento](documentacao/solucao-e-validacao.md#10-limitações-da-solução).

### Testes simulados

```bash
bash testes/testar-scripts.sh
```

Os testes requerem Bash, `jq` e utilitários básicos do Linux. Usam comandos de áudio simulados e dispensam uma sessão de áudio. A recuperação audível registrada nas evidências corresponde à intervenção manual original.

## 10. Competências aplicadas

- Administração de sistemas Linux.
- Troubleshooting.
- Investigação de falhas de software.
- Análise de parâmetros de processos e fluxos de áudio.
- Metodologia experimental.
- Shell Script.
- Engenharia de Software.
- Documentação técnica.
- Controle de versões com Git.

## 11. Autor

**Gabriel Diniz**

Estudante de Engenharia de Software e profissional de Tecnologia da Informação.

[Perfil no GitHub](https://github.com/GabriellDinizz)

## 12. Licença

Este projeto está disponível sob a [licença MIT](LICENSE).

## 13. Limitações

O estudo descreve um incidente observado em um único computador. A falha original ainda não foi reproduzida de forma controlada. A persistência da recuperação após a recriação do fluxo ou o reinício da sessão continua em aberto. Use o ID atual do fluxo, pois esses identificadores são temporários. Um ganho abaixo de 1,0 também pode corresponder a um ajuste intencional.

## 14. Uso de inteligência artificial

A inteligência artificial foi utilizada como ferramenta de apoio à investigação, à organização e revisão da documentação e ao desenvolvimento dos scripts Bash. As conclusões sobre a falha e a recuperação do áudio se baseiam nas consultas executadas e na observação da reprodução durante a investigação.
