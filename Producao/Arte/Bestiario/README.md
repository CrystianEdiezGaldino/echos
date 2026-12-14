# Bestiário

[Arte](../README.md) · [Ficha ilustrada](<../../../Bestiário de Ecos do Destino.png>) · [Encontros e fases](../../../Echoes_of_Fate_Docs/Docs/05-Expedicoes.md)

Começar pelo [Cervo da Maré](CervoDaMare/README.md), que já tem três vistas, e pelo Siri de Sal, que ensina a leitura de perigo no cais. A ficha cobre seis criaturas. Para as demais, produzir o estudo de silhueta antes da textura.

| Criatura | Referência disponível | Ação a produzir e validar |
|---|---|---|
| Cervo da Maré | Ficha e três vistas | Baixar a cabeça, avançar, recuperar e perder a máscara |
| Siri de Sal | Ficha | Erguer uma pinça acima da carapaça azul. Testar dois Siris juntos no cais |
| Água-viva | Ficha | Inflar a campânula antes do pulso. Ler o círculo sob a transparência |
| Vigia Oco | Ficha | Girar o escudo refletor. Preservar o vazio central e a leitura das costas |
| Musgo Vivo | Ficha | Ligar a cura a um aliado e romper o vínculo ao interromper |
| Garça de Cinza | Ficha | Fazer rig de ave, abrir leque de cinzas em 1,4 s e avisar o pouso por 2 s em círculo de 3 m |
| Enguia | Estudo pendente | Ondular ao longo de uma linha com saída lateral |
| Eco Perdido | Estudo pendente | Repetir o avanço com silhueta distinta do eco aliado |
| Gaivota de Vidro | Estudo pendente | Projetar a sombra antes do pouso |
| Caramujo | Estudo pendente | Deixar uma trilha de lentidão com início e fim visíveis |
| Caranguejo Coral | Estudo pendente | Proteger o menor sem esconder a pinça dele |
| Sineiro Vazio | Estudo pendente | Exibir a canalização de reforços e o cancelamento |

## Modelos no jogo (14/12/2026)

Todos estão em `game/art/models/<id>/` e aparecem só na cena de teste (cenário `bestiario`; Anil e objetos no cenário `anil_objetos`). Clipes comuns dos adversários: parado e andar (repetem), ataque com o golpe em 1,0 s, dano e morte. Cada pasta de produção guarda o script de esqueleto e animação e a folha de conferência em `conferencia/folha_animacoes.png`.

| Modelo | Origem | Script | Observação |
|---|---|---|---|
| Água-viva, Vigia Oco, Musgo Vivo, Siri de Sal, Garça de Cinza | Tripo Studio (multivista) | `<Pasta>/scripts/*_animacoes.py` | Garça com clipe `pouso` |
| Enguia | API do Tripo, texto (P2) | `Enguia/scripts/enguia_animacoes.py` | Corrente de 7 ossos que ondula; morte de barriga para cima |
| Eco Perdido | API do Tripo, texto (P2) | `EcoPerdido/scripts/eco_animacoes.py` | Bípede; morte ajoelha e se desfaz. Silhueta de múmia: rever o tom |
| Gaivota de Vidro | API do Tripo, texto (P2) | `GaivotaDeVidro/scripts/gaivota_animacoes.py` | Paira a 0,8 m; ataque é mergulho |
| Caramujo | API do Tripo, texto (P2) | `Caramujo/scripts/caramujo_animacoes.py` | Concha rígida; antenas recolhem no dano e na morte |
| Caranguejo Coral | API do Tripo, texto (P2) | `CaranguejoCoral/scripts/caranguejo_animacoes.py` | Um osso por pata solta; pinçada com as duas garras |
| Sineiro Vazio | API do Tripo, texto (P2) | `SineiroVazio/scripts/sineiro_animacoes.py` | Clipe `cura` = toca o próprio sino na canalização de reforços |
| Anil (NPC) | API do Tripo, texto (P2) | `Anil/scripts/anil_animacoes.py` | Clipes parado, falar, andar; osso de cauda |
| Bússola da Iara, Sino Mudo | API do Tripo, texto (P2) | `scripts/prop_estatico.py` | Sem animação; 0,18 m e 0,3 m |

Os modelos da API não têm rig do Tripo: o esqueleto sai de `scripts/rig_auto.py` (peso por distância ao osso, peças soltas da malha com dono próprio) e, nos bípedes, de `scripts/rig_biped.py`. Os FBX e as prévias da API ficam em `API_Lote1/` e `API_Lote2/`; o cliente da API é `scripts/tripo_api.py` (chave lida de `Documents/tripo.txt`, nunca impressa).

## Teste por criatura

- [ ] Comparar silhueta ao lado de Ari. Marcar espiral dourada e fissuras de corrupção em regiões distintas.
- [ ] Preparar repouso, deslocamento, aviso, ação e recuperação. Alinhar o aviso ao evento de jogo.
- [ ] Rever a leitura em escala de cinza e com o efeito de aliados por cima. Guardar uma captura do aviso e outra do impacto.
- [ ] Medir triângulos, materiais e tempo de quadro com a quantidade prevista na sala. Usar os limites próprios do guardião quando definidos.
