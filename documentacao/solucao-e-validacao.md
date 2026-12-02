# Solução e validação

## 1. Objetivo

Registrar a intervenção manual que restaurou o ganho escalar do fluxo afetado e a verificação da recuperação do áudio.

## 2. Pré-requisitos

- Sessão Linux com PipeWire e WirePlumber.
- Fluxo de reprodução da aplicação afetada presente no grafo de áudio.
- Permissão para consultar e alterar os parâmetros desse fluxo.
- `wpctl` e `pw-cli` para as consultas manuais. As dependências do script de restauração estão no [README](../README.md#restauração).

## 3. Precauções

Identifique o fluxo afetado e registre seus parâmetros atuais. Reduza preventivamente o volume da saída usada pela aplicação antes de restaurar o ganho. Um ganho abaixo de 1,0 pode ser intencional, portanto confirme que o fluxo apresenta o sintoma descrito antes de intervir. Execute como usuário da sessão de áudio.

## 4. Procedimento de recuperação

### 4.1. Identificar e inspecionar o fluxo

Use `wpctl status` com a aplicação em reprodução. Substitua `ID_DO_NO` pelo ID atual do fluxo nos comandos abaixo.

```bash
pw-cli info ID_DO_NO
pw-cli enum-params ID_DO_NO Props
```

Verifique a classe do nó e os parâmetros `volume`, `channelVolumes`, `mute`, `softVolumes` e `softMute`. O script de restauração atua sobre o ganho escalar `Props.volume` de um fluxo de reprodução.

### 4.2. Reduzir o volume da saída

Na investigação, o volume da saída padrão foi reduzido para 30% com `wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.3`. Em outra sessão, reduza o volume da saída efetivamente usada pela aplicação. O identificador especial do comando refere-se à saída padrão.

### 4.3. Restaurar o ganho escalar

O [registro da intervenção](../evidencias/chrome-depois.txt) documenta o ajuste manual de `Props.volume` para 1,0 no fluxo do Chrome. O ID 98 naquele registro correspondia à sessão investigada.

Para repetir o procedimento com as verificações do repositório, execute `./scripts/restaurar-ganho.sh` na raiz do projeto e informe o ID atual. Confira a identificação do fluxo, o ganho e a saída de áudio antes de confirmar com `RESTAURAR`.

## 5. Validação técnica

Uma nova consulta com `pw-cli enum-params` registrou `Props.volume` em 1,000000 após a intervenção original.

## 6. Comparação dos resultados

| Indicador | Antes | Depois |
|---|---:|---:|
| Ganho escalar | 0,003906 | 1,000000 |
| Ganho relativo | 0,3906% | 100% |
| Ganho relativo em decibéis | ≈ −48,16 dB | 0 dB |
| Silenciamento | Não | Não |
| Reprodução sonora | Anormalmente baixa | Normal |

Os valores quantificam o ganho do fluxo. A recuperação da reprodução foi avaliada por observação audível.

## 7. Validação funcional

O usuário confirmou a recuperação audível do volume do Google Chrome após a intervenção manual.

## 8. Teste posterior com microfone

Em uma utilização posterior do microfone durante uma conversa com o ChatGPT, o ganho escalar permaneceu em 1,000000. A anomalia não voltou a ocorrer nas condições do [teste registrado](../evidencias/teste-microfone.txt).

## 9. Resultados

| Critério | Resultado |
|---|---|
| Identificação do fluxo afetado | Confirmada |
| Identificação do ganho anormal | Confirmada |
| Restauração e verificação do ganho escalar | Confirmadas na intervenção manual |
| Recuperação audível | Confirmada |
| Reprodução controlada da falha original | Não estabelecida |
| Identificação da causa raiz | Pendente |

## 10. Limitações da solução

A mitigação se aplica a um fluxo específico. A persistência da recuperação após reinicializações ou recriações do fluxo permanece em aberto.

O script verifica a identidade do nó pelo serial antes da alteração e consulta o resultado após a escrita. A consulta e a escrita são operações separadas. Se o nó for recriado nesse intervalo, ainda existe a possibilidade de o PipeWire reutilizar o ID. Mantenha a aplicação e o fluxo ativos enquanto o script roda.

Os testes automatizados usam comandos simulados. A validação da recuperação audível refere-se à intervenção manual original.

## 11. Trabalhos futuros

- Investigar possíveis eventos desencadeadores e avaliar a recorrência.
- Realizar testes controlados da hipótese de *audio ducking*.
- Compartilhar os resultados com a comunidade técnica.

## 12. Conclusão

A restauração do ganho escalar foi validada como mitigação no ambiente investigado. A causa raiz da atenuação permanece indeterminada.
