# Apresentação · personagem, câmera e legibilidade

## Aprovar uma esquina do porto

- [ ] Comparar [Ari](../../../AriMare/Ari.glb) em repouso, caminhada e corrida com o [estudo em aquarela](../../../Echoes_of_Fate_Docs/Referencias/AriAquarela.png). Conferir pés, contato com o chão, emenda do pescoço, volume das mechas e colisão visual com a roupa durante as transições.
- [ ] Colocar piso, parede e vegetação no mesmo enquadramento. Comparar papel e traço sépia ligados e desligados em movimento. Verificar que o grão não cobre textos e que os ornamentos não parecem avisos de combate.
- [ ] Observar a cena em 720p e 1080p. Registrar equipamento, resolução, qualidade, tempo de quadro e quedas durante a troca de câmera. A meta inicial de 60 quadros/s em 1080p ainda depende da definição da máquina de referência.

## Testar a câmera em dois clientes

| Situação | Comportamento esperado |
|---|---|
| Expedição e chefe | Vista de cima, inclinação de teste de 55°. Avatar ocupa 9–12% da altura, ou 7–9% no chefe. Dissolver obstáculos à frente da câmera |
| Passeio pelo porto | Inclinação de teste de 40°. Avatar ocupa 13–16% |
| A entra na zona Cena enquanto B permanece fora | A aproxima em 1,2 s e volta ao sair. B conserva seu enquadramento. Movimento segue a tela de cada cliente |
| Quadro fixo em escadaria | A câmera só corrige a margem segura e cede lugar à próxima zona ao fim da passagem |
| Alerta, perigo ou dano | Retorno à vista de cima em 0,4 s, sem reiniciar o plano de cena durante combate |
| Movimento reduzido | Corte com fusão curta e opção de tremor zero |

## T10 e T14

No Cervo, conferir a faixa de 3 × 12 m durante o aviso de 1,2 s, a chifrada frontal e o centro seguro do anel mesmo com quatro efeitos cosméticos. Repetir sem som e com interface a 150%. Guardar capturas no início e no fim de cada aviso. Verificar que o marcador do sino só aparece ao vencer, que aliados fora da tela têm indicação e que a ação disponível continua legível.

Ver [Combate e câmera](../../../Echoes_of_Fate_Docs/Docs/04-Combate.md), [Arte](../../../Echoes_of_Fate_Docs/Docs/07-Arte.md) e [Interface](../../../Echoes_of_Fate_Docs/Docs/08-Interface-Audio.md).
