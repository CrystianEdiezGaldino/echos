# Maré • guia de blocagem e ritmo

A campanha solo tem meta de 120 a 180 minutos. O orçamento central é de 150 minutos, com 53 para o prólogo e a Maré, 57 para Cinza e 40 para Vento e o epílogo. Medir com jogadores novos, incluindo conversas e tentativas. Aumentar distâncias só quando houver uma escolha ou uma revelação no percurso.

## Leitura do terreno

![Mapa da Maré](MapaMare.png)

O norte fica no alto. O cais está à esquerda, o farol à direita. Cada ponte liga dois centros separados por 72 m. As áreas são estimativas horizontais da grade acima do nível da água. Incluem taludes. O piso caminhável ainda precisa de validação com o controlador do jogador.

| Ilha | Antes → agora em m² | O que já aparece | Próxima interação a testar |
|---|---:|---|---|
| Porto | 2.153 → 4.824 | Rampa do cais, praça, barraca e casa ao sul | Iara entrega a bússola. Na barraca, uma marca de maré mostra ao jogador onde o cais ficava antes da reversão. A volta pela costa revela a ponte. |
| Templo | 1.953 → 4.083 | Três altares e desvio ao norte com grade de bronze | Depois da primeira placa dupla, o assobio de Nilo vem da esquerda. Testar se o jogador percebe o desvio S01 e consegue voltar à ponte sem refazer o quebra-cabeça. |
| Arena | 1.744 → 3.991 | Clareira central livre e alça ao sul | Apresentar a placa lateral antes do encontro. Reservar o mirante para observar a arena e ouvir Anil depois de acalmar o Cervo. A integração da criatura é independente. |
| Sino | 1.878 → 4.626 | Torre e subida entre rochas até 8 m | Antes do toque, enquadrar Sálvia junto ao sino. Do alto, mostrar a luz do farol atravessando a névoa e indicar a saída. |
| Farol | 1.983 → 4.097 | Farol e casa junto à enseada | Mostrar o mapa de Nilo ou a bússola na janela conforme S01. Encerrar com a costa do próximo ato no horizonte. |

## Como construir a próxima cena

1. Bloquear a chegada, a decisão e a saída em volumes simples. Testar pela câmera de jogo se o próximo marco aparece antes da bifurcação. Reservar 6 m para a rua do porto e 3 m para trilhas secundárias.
2. Fazer o caminho direto funcionar primeiro. Uma volta opcional precisa revelar outra perspectiva, uma memória ou um atalho. Se o jogador percorre 20 segundos sem descobrir nada, aproximar o destino antes de inserir mais objetos.
3. Montar o trecho cais → Iara → placa do templo → decisão de seguir o assobio. Testar as duas escolhas. Registrar quanto tempo foi gasto em movimento, leitura, raciocínio e repetição. Meta inicial de 23 min para os capítulos 1 e 2, mais 8 para S01.
4. Validar colisões das construções, declives, encontro com as pontes e oclusão de Ari pelas copas. Os objetos decorativos novos ainda são volumes de referência. Preservar a leitura dos sinais de jogo em 720p.
5. Para Cinza, usar terraços e uma descida à Forja Baixa. Para Vento, ilhotas verticais e travessias de eco. Evitar repetir a sequência de cinco pontes da Maré. Aprovar uma sequência completa antes de produzir os demais mapas.

## Reprodução

Abrir res://world/ilhas/passeio_camera.tscn em Forward+. Para salvar as vistas, passar -- --pranchas=C:/workspace/ ao executar a cena. A pasta de destino precisa existir. A saída lista área, altura central e cotas das extremidades de cada ponte. O tabuleiro está a 1,75 m e o cais a 1,50 m.

Em desenho.gd, DESTINOS define dois pontos por ilha em coordenadas locais (x, z, altura). A rota determina a máscara do piso no UV2 e a malha que gera a colisão. Manter livres os acessos, o centro da arena e os marcadores existentes. Validar as mecânicas em tests/cenas/cena_teste.tscn antes da integração à campanha.
