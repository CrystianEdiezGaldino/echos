# Diálogos e narração

Versão 0.1 · 14/12/2026 · Proposta. História no [capítulo 13](13-Historia.md), roteiro no [capítulo 14](14-Roteiro.md). Os arquivos `game/shared/data/dialogue/*.json` **não** foram alterados. Este capítulo só propõe o texto e o formato.

## Regras de escrita

1. **Português do Brasil falado.** "Você", "a gente", "tá" só na boca de quem fala assim (Nilo). Nada de "vós", nada de tom épico.
2. **Frases curtas.** Uma fala tem no máximo duas linhas da caixa, cerca de 110 caracteres. Se precisar de mais, vira duas falas.
3. **Mostrar pela ação.** O gesto vem antes da fala, no campo `gesture`, e diz o que o corpo faz, não o que a pessoa sente. "Ela volta a desenhar, rápido demais" em vez de "ela está nervosa".
4. **Sem exposição pesada.** Nenhuma fala explica o mundo por mais de uma frase. A história de Orla chega por conchas, cartas, objetos e meias frases. Se o jogador precisa saber algo para jogar, o HUD mostra. A fala não diz "aperte V".
5. **Subtexto.** Cada personagem esconde uma coisa (tabela abaixo). Ninguém diz o próprio medo em voz alta antes do Ato III.
6. **Tom de paz.** Nenhuma ameaça de morte, nenhum xingamento, nenhum grito. Conflito é discordância dita com calma. As criaturas são "acalmadas", nunca "mortas".
7. **Protagonista sem gênero na fala dos outros.** NPCs falam com "você" e evitam adjetivos e artigos que concordam com o Retornante ("cansado", "um Retornante"). Use "Você chegou", "Quem ouve os dois toques", "Retornante" sem artigo. O campo `gesture` aparece na tela, então segue a mesma regra e trata o protagonista por "você". Nas direções de cena deste capítulo, "o Retornante" é só indicação para quem monta a cena. Ao virar `gesture`, vira "você".
8. **Escolhas.** De duas a quatro, até cerca de 40 caracteres, na voz do Retornante: curtas, nunca agressivas. Quando a conversa é com Sálvia, há sempre uma opção que pergunta sobre ela (escuta) e uma que a confronta, sem marcar qual é "a certa".
9. **Cada cena muda algo.** Uma conversa termina com alguém sabendo, decidindo ou fazendo algo que não fazia antes. Se nada muda, a conversa sai do roteiro.
10. **Ecos de fala.** Frases-chave voltam mais tarde em outra boca ("Cheguei tarde", "Viu quem ficou lá?", "Ela sobe sozinha"). O Guardião do Eclipse fala só com essas frases.

## Vozes

| Pessoa | Vocabulário e ritmo | Subtexto | Nunca diz | Exemplo |
|---|---|---|---|---|
| Iara | Distâncias, rotas, passos, traços de mapa. Ritmo rápido, frases que se corrigem no meio | Medo de ter apagado o pai do mapa | "Estou com medo" | "Daqui até a ponte são trezentos passos. O céu não vai esperar." |
| Nilo | Imperativos curtos de barco. Pisa, volta, segura, rema. Usa "tá" | O trato com a Ordem. Vergonha | Nada sobre a Ordem antes do capítulo 10 | "Rema primeiro. Pergunta depois." |
| Tain | Ritmo em três batidas. Diz "sinto" onde outros dizem "ouço". Gesto antes de toda fala | Estava com Alba. Não toca sino há vinte anos | "Ouvi" | "Curto, curto, longo. Começo agora." |
| Sálvia | Frases completas, calmas e formais. Responde pergunta com pergunta. Fala de Alba no presente. Volta sempre à palavra "manhã" | Chegou tarde ao segundo toque | Nada em voz alta. Nenhuma exclamação | "Amanhã o porto vai lembrar de uma manhã melhor." |
| Anil | Seco, breve, ironia mansa. Fala com o jogador de igual para igual. Rabugento por fora | Era o gato de Alba e sente falta dela | Regras de jogo, números, botões | "Você chegou tarde. Acontece. A maré dá outra volta." |
| Retornante | Só escolhas. Curiosidade, gentileza, franqueza | O que a maré levou de cada um | Ameaças | "Quem você perdeu?" |
| Guardião do Eclipse | Só frases já ditas por outros no jogo, cortadas e sobrepostas | É a soma do que ficou para trás | Frase nova | "Viu quem ficou… Esse toque não é… Já passei por aqui." |
| Alba | Uma frase, alegre, gritada de longe | Nenhum. É só uma manhã | Qualquer outra coisa | "Sálvia, olha! Ela sobe sozinha!" |

## O narrador

**Quem é.** Anil, o gato mago índigo, dono do diário. Narra no passado, como quem conta o que escreveu, e às vezes fala direto com o jogador.

**Quando fala.**
- No prólogo e no epílogo, em narração sobre a imagem.
- Na abertura de cada capítulo, numa frase sobre o cartão de capítulo.
- Numa frase quando o jogador cai e a sala recomeça (lista abaixo, sorteada sem repetir).
- Nas viradas em que ninguém mais está presente: a máscara do Cervo caindo e a Torre ficando no horizonte.

**Quando não fala.** Nunca durante combate, nunca para explicar mecânica e nunca por cima de outro personagem. No máximo uma narração a cada cinco minutos de jogo, fora prólogo e epílogo.

**Formato.** Fala de narração usa `"speaker": "Anil"`, `"speaker_id": "anil"` e `"speaker_kind": "narrador"`. Sem retrato na tela, a fala aparece como legenda sobre papel, sem caixa (*mudança no jogo* 11 do capítulo 14). Quando Anil está em cena, ele fala como NPC comum, com retrato.

**Quedas.** "De novo. Com calma." · "O chão também é paciente." · "Você já fez pior. Eu vi." · "Respira. O sino espera." · "Essa parte eu pulo no diário."

## Falas-chave por capítulo

Formato de roteiro: a ação visual vem entre colchetes, antes da fala. "(narração)" indica Anil sem retrato. "(bússola)" indica voz pela bússola, com o retrato de quem fala esmaecido.

### Prólogo • A tentativa

> [Tela preta. Mar ao longe. Nenhuma música.]
> ANIL (narração): Todo sino de Orla tem duas vozes.
> [Aguada violeta sobe da base da tela e vira a escadaria do sino sob o eclipse. O Retornante já está no meio da subida.]
> ANIL (narração): Naquele dia, este não teve nenhuma.
> [O Retornante puxa a corda. O badalo bate. Legenda: "[silêncio]". As bordas da tela se desfazem em aguada. Fica a silhueta azul segurando a corda.]
> ANIL (narração): Você chegou tarde. Acontece. A maré dá outra volta.
> [Papel branco. Cartão: "Capítulo 1 · O cais que mudou de lugar".]

### Capítulo 1 • O cais que mudou de lugar

> ANIL (narração, cartão): Acordar no mesmo dia é estranho. Acordar no mesmo cais, pior.
> [Iara, sentada no mapa azul, apaga uma ponte com o polegar e a redesenha um palmo para a esquerda.]
> IARA: Desenhei essa ponte ontem. Hoje o rio passa onde ficava a minha casa.

Escolhas:
1. "Eu já vi este dia." → [Iara para o lápis no ar.] IARA: Então me conta como termina. [Ela balança a cabeça antes da resposta.] Não. Melhor não. *(marca `contou_iara`)*
2. "Que casa?" → IARA: A minha e do meu pai. Ele sumiu na mesma noite. [Ela volta a desenhar, rápido demais.]
3. "Você está bem?" → IARA: Estou a dois passos de estar. [Sorri torto.]

> [Iara estende uma bússola de bronze com a agulha em espiral.]
> IARA: Você ouviu as duas versões do toque, não ouviu? Então leve isto. Era do meu pai.
> IARA: A bússola não aponta o norte. Aponta o que ainda vale a pena lembrar.
> [Na grade de treino. A bússola esquenta na mão.]
> NILO (bússola): Pisa na pedra até ouvir dois toques. Agora volta. Viu quem ficou lá?

### Capítulo 2 • Templo das Marés

> ANIL (narração, cartão): O templo guarda água. A água guarda o resto.
> [Terceiro altar acende. A água sobe. As faces de pedra abrem a boca de leve. Legenda em itálico, vindo das faces.]
> VOZ DO RETORNANTE (sussurro): Já passei por aqui. Era mais escuro.
> [Na saída, o céu passa do azul ao violeta. Um assobio de duas notas vem da esquerda.]
> IARA (bússola): O céu mudou de cor. Daqui até a ponte são trezentos passos. Ele não vai esperar.

### Desvio • O assobio (S01)

> [Cela de bronze. Nilo sentado, o remo atravessado nos joelhos. Ele para de assobiar quando vê o Retornante.]
> NILO: A fechadura cedeu. Eu sabia que alguém seguiria o assobio.

Escolhas:
1. "Por que a Ordem prendeu você?" → NILO: Rema primeiro. Pergunta depois.
2. "Iara está procurando você." → [Nilo aperta o remo.] NILO: Ela tá bem? [Pausa.] Então segue. Eu acho o caminho.

> [Nilo ajeita o gorro e entra na água empurrando o barco. Na cela fica uma folha de mapa dobrada.]

### Capítulo 3 • A ponte e o Cervo

> ANIL (narração, cartão): Uma ponte inteira é só uma ponte. Uma ponte quebrada é uma pergunta.
> [Quadro fixo na ponte quebrada. A bússola vibra.]
> NILO (bússola): Ponte quebrada. As tábuas sobem com peso na pedra. Saiu da pedra, afundam.
> [Nilo diz só o problema, nunca a solução. O jogador descobre o eco na placa sozinho. Legenda curta, sem tirar o controle.]
> [O Cervo a zero PV. Ele abaixa a cabeça devagar. As galhadas passam do laranja ao azul. A máscara de sal desliza e bate na pedra. Ao longe, o som de uma onda recuando.]
> ANIL (narração): Ele não estava atacando o porto. Estava segurando o mar.
> [O Retornante vira a máscara. Por dentro, um anel de bronze gravado.]
> IARA (bússola): Esse anel é da Ordem do Horizonte. Eles marcam tudo o que querem guardar.

### Capítulo 4 • O primeiro toque

> [Mesmo quadro do prólogo, céu menos escuro. Tain sentado no último degrau, a palma da mão no sino.]
> TAIN: [Levanta o rosto devagar.] Eu afino. Não toco.
> [O Retornante toca. O primeiro toque sai inteiro. Um terço do sol volta. A silhueta azul aparece ao lado da corda por um segundo e some. O bronze começa a segunda badalada.]
> [Sálvia já está ali. A sombra dela chega pelo chão um passo depois. Ela pousa a mão no sino. O som morre.]
> SÁLVIA: Esse toque não é o seu. Ainda não.

Escolhas (escuta 1):
1. "Quem você perdeu?" → [Sálvia olha para a própria sombra.] SÁLVIA: Você ouve demais para quem acabou de chegar. *(marca `ouviu_salvia_1`)*
2. "O porto quase sumiu." → SÁLVIA: Quase. Amanhã ele vai lembrar de uma manhã melhor.
3. "O que tem no segundo toque?" → SÁLVIA: Uma despedida. Ninguém deveria ser obrigado a ouvir.

> [Sálvia desce a escada sem pressa. A sombra demora a ir junto.]
> TAIN: [Tira a mão do bronze e olha a palma.] Senti os dois. O segundo ela segurou.

### Capítulo 5 • A luz do farol

> ANIL (narração, cartão): Todo farol tem um gato. Este tem um diário também.
> [Anil sentado no diário aberto, sem levantar a cabeça.]
> ANIL: O diário é meu. Você pode escrever nele, se não borrar.

Com Nilo solto (S01):
> [Um barco atraca. Nilo joga a corda para Iara sem olhar para ela.]
> NILO: Segura.
> IARA: [A corda escorrega da mão dela uma vez antes de ela firmar.] Pai.
> [Nilo tira do casaco uma folha dobrada e entrega. Iara abre, olha a letra e depois olha para o Retornante.]
> IARA: Meu pai voltou com o barco. E trouxe um mapa com a sua letra.

Sem Nilo:
> [Iara amarra a bússola num barbante e a pendura na janela do farol, virada para o mar.]
> IARA: Para o assobio achar o caminho.

### Capítulo 6 • Costa das Conchas

> ANIL (narração, cartão): O mar devolve o que leva. Só não devolve inteiro.
> [O Retornante levanta uma concha rosada. Legenda com direção, vindo da concha: uma risada de criança.]
> VOZ NA CONCHA: Sálvia! Olha!
> [Anil para no meio da areia, as orelhas em pé. Fica olhando o mar por dois segundos.]
> ANIL: Nada. Vamos.

### Capítulo 7 • Falésias do Sal

> ANIL (narração, cartão): Subir é fácil. Difícil é não olhar para baixo.
> [Tain vira o sino pequeno do Sineiro acalmado e passa o polegar numa marca: três riscos e um ponto.]
> TAIN: Três riscos. Um ponto. Minha marca.

Escolhas:
1. "Você não sabia." → TAIN: Não sabia. Mas senti que soava oco. E fundi mesmo assim.
2. "Então ajude a desfazer." → [Tain guarda o sino no avental.] TAIN: Curto, curto, longo. Começo agora.
3. "Quem pediu esses sinos?" → TAIN: Uma voz que nunca sobe. Você já ouviu.

### Capítulo 8 • A Forja Baixa

> ANIL (narração, cartão): Aqui fazem sinos com o que as pessoas esqueceram de guardar.
> [O teto range. Pó cai como areia fina. À esquerda, prateleiras de conchas. À direita, moldes de bronze.]
> IARA (bússola): Arquivo à esquerda, moldes à direita. O teto tem uns trinta passos de paciência.

Escolhas:
1. "As vozes das pessoas." *(marca `forja_arquivo`)* → carta de Alba, lida em legenda: "Hoje o Anil dormiu no meu mapa de vento. A Sálvia diz que gato não lê. Ele lê, sim."
2. "Os moldes do sino." *(marca `forja_moldes`)* → no molde do Sino do Vento, o nome Alba e uma anotação com a letra de Sálvia: "Cheguei tarde."

### Capítulo 9 • A Garça e o segundo sino

> ANIL (narração, cartão): Fumaça demais esconde até quem está pedindo ajuda.
> [A Garça a zero PV. Ela abre as asas, e a cinza se espalha como aguada cinza sobre a tela. Ao longe aparecem ilhas no ar e uma torre.]

Cena completa com Sálvia e Anil: ver o exemplo em formato de dado, mais abaixo.

### Capítulo 10 • O que a maré levou

Com Nilo solto:
> [Mesa do farol. Iara desenha. Nilo senta do outro lado e gira o gorro nas mãos.]
> NILO: Eles prometeram a manhã em que você cabia no barco.
> IARA: [O lápis para.] E eu? A de agora?
> NILO: Não cabia. Foi aí que eu voltei atrás.

Escolhas (sem marca de final):
1. "Ele voltou atrás, Iara." → IARA: [Ela empurra o mapa para o meio da mesa.] Então me ajuda a desenhar a volta.
2. "Fale com ele, não comigo." → [Iara olha para o pai pela primeira vez na cena.] IARA: Você ainda rema torto para a esquerda?
3. [Ficar em silêncio.] → [Nilo estende a mão aberta sobre o mapa. Depois de um tempo, Iara põe o lápis nela.]

> [Anil no parapeito, de costas para o mar.]
> ANIL: O que a maré levou de você?

Escolha única, conforme o personagem (*mudança no jogo* 17):
- Aria: "Uma melodia. Só lembro que tinha vento."
- Bram: "Um farol. Era menor que este."
- Íris: "Meu rosto. O de antes."

> ANIL: Hum. Guardar o que perdeu é pesado. Aceitar deixa a gente mais leve. Você vai sentir no peito quando precisar.
> [O despertar acende na barra.]

### Capítulo 11 • As Ilhas Suspensas

> ANIL (narração, cartão): Você já fez este caminho. Só não lembra que fez.
> [Última página de mapa, presa numa pedra. Letra do Retornante, tinta borrada.]
> PÁGINA: Desta vez, não suba sozinho.
> IARA (bússola): Três piscadas do farol. Na primeira, Tain. Na segunda, a Cinza. Na terceira, você. Eu conto o tempo.

### Capítulo 12 • A manhã de Alba

> ANIL (narração, cartão): Toda casa tem uma manhã preferida. Esta não deixa outra entrar.
> [Jardim de sol. Uma menina corre de costas com uma pipa.]
> ALBA: Sálvia, olha! Ela sobe sozinha!
> [Sálvia sentada no banco, as mãos no colo, os olhos na pipa.]
> SÁLVIA: Toda manhã ela solta a linha um pouco mais. Toda manhã eu acho que hoje a pipa vai embora. Nunca vai.

Escolhas (escuta 3):
1. "Como ela era?" → SÁLVIA: Barulhenta. Chegava antes de todo mundo. [Ri baixo.] Em tudo. *(marca `ouviu_salvia_3`)*
2. "Ela escreveu que o Anil lia." *(só com `forja_arquivo`)* → SÁLVIA: [Quase sorri.] Ele lia. *(marca `ouviu_salvia_3`)*
3. "Você chegou tarde. Eu também." *(só com `forja_moldes`)* → [Sálvia olha para o Retornante pela primeira vez.] SÁLVIA: Então você sabe quanto pesa a corda. *(marca `ouviu_salvia_3`)*
4. "Isso não é ela. É uma manhã." → SÁLVIA: Eu sei. É a única que eu tenho.

Convite:
1. "Toque o segundo comigo."
   - Com duas ou mais escutas: [Sálvia se levanta. A sombra se levanta junto, ao mesmo tempo, pela primeira vez.] SÁLVIA: Eu não sei me despedir. Mas sei segurar uma corda. *(marca `salvia_aceita`)*
   - Com menos de duas: SÁLVIA: Ainda não sei como. Vá. Eu fico mais um pouco. *(marca `salvia_fica`)*
2. "Fique, se precisar." → SÁLVIA: Obrigada. Ninguém nunca me disse isso. *(marca `salvia_fica`)*

### Capítulo 13 • O terceiro toque

> [O Guardião se forma do escuro. A silhueta do Retornante no peito dele. As vozes chegam sobrepostas, com legenda em itálico.]
> GUARDIÃO: Viu quem ficou… Esse toque não é… Hoje o rio passa… Já passei por aqui.
> [A zero PV, o Guardião se desfaz em fios azuis. Fica a silhueta do prólogo, segurando a corda.]
> [Ao longe, a luz do farol pisca uma vez. Toca a Maré. Pisca de novo. Toca a Cinza. Pisca a terceira vez.]
> [O Retornante segura E. Primeiro toque do Vento.]

Final A:
> [Passos na escada. Sálvia sobe com a sombra colada aos pés. Ela põe a mão na corda, ao lado da do Retornante.]
> SÁLVIA: Tchau, Alba.
> [Segundo toque. Lá embaixo, no jardim, a linha da pipa se solta, e a pipa sobe até sumir no claro.]

Final B:
> [A silhueta azul põe a mão na corda ao lado da do Retornante.]
> [Segundo toque. A Torre se solta das ilhas e se afasta até o horizonte. Uma janela continua acesa nela.]
> ANIL (narração): Algumas pessoas precisam de mais uma manhã. A janela fica acesa.

### Epílogo • Amanhecer

> ANIL (narração, cartão): Depois do eclipse, as ilhas lembram de si. Algumas lembram melhor.

Quadros (cada um toca ao se aproximar):
- Nilo solto: [Nilo rema. Iara, sentada na proa, desenha.] NILO: Esquerda. IARA: Eu sei, pai.
- Sem Nilo: [Lamparina acesa no fim do cais.] Página do diário: "O assobio ainda vem com a maré."
- Arquivo: [Gente no cais dizendo o próprio nome em voz alta, um depois do outro.]
- Moldes: [Tain bate um sino novo, com a mão no bronze.] TAIN: Senti. Os dois.
- Final A: [Sálvia no cais, Anil no colo, mostrando a uma criança como pôr a mão no sino.] SÁLVIA: Primeiro a gente lembra. Depois a gente deixa ir.
- Aria: [Assobia uma melodia de vento, inteira.]
- Bram: BRAM: Deixa que eu cuido da luz.
- Íris: [Olha o próprio reflexo na água.] ÍRIS: Oi.

Fechamento no farol:
> [Anil fecha o diário com a pata.]
> ANIL (Final A): Eu era o gato da Alba. Agora sou o gato de quem lembra dela. Dá menos trabalho do que parece.
> ANIL (Final B): Fico aqui no farol. Alguém tem que olhar a janela.
> ANIL (narração, os dois finais): Todo sino de Orla tem duas vozes. Hoje, os três tiveram.

## Exemplo completo de cena no formato do jogo

Cena do capítulo 9, depois do primeiro toque do Sino de Cinza. Proposta de novo tópico em `salvia.json`. Usa o formato já lido pelo `DialogueRunner`: `topics → lines` com `speaker`, `text` e `gesture`, e `choices` com `text` e `next`. Escolhas com `conditions` só aparecem para quem tem a marca. `"_fim"` encerra a conversa.

Como a escolha vira marca: o `next` leva a um tópico `manual` cujas `intents` trazem `{"type": "story_choice", "flag": "..."}`. O runner junta as intents dos tópicos visitados e as envia ao servidor quando a conversa termina. O servidor grava a marca na conta (*mudança no jogo* 2 do capítulo 14). Se a conversa for cancelada, nada é gravado. Por isso cenas com marca de final são cinemáticas que não se cancelam ao sair do alcance.

```json
{
  "npc_id": "salvia",
  "display_name": "Sálvia",
  "portrait": "res://client/dialogue/portraits/salvia.png",
  "topics": [
    {
      "id": "sino_de_cinza",
      "priority": 60,
      "conditions": [{"mission": "M10", "is": "active"}, {"run_flag": "sino_cinza_primeiro_toque"}],
      "lines": [
        {"speaker": "Sálvia", "gesture": "O segundo toque começa a subir do bronze. Sálvia está a um passo do sino, as mãos fechadas na frente do manto. Ela não estende a mão.", "text": "Desta vez eu não vou segurar. Quero ver se você aguenta ouvir."},
        {"speaker": "Anil", "speaker_id": "anil", "gesture": "Anil desce da pedra, atravessa o ninho sem pressa e se senta na barra do manto dela.", "text": "[ronrona]"},
        {"speaker": "Sálvia", "gesture": "Ela se abaixa devagar. A sombra demora para se abaixar junto.", "text": "Anil? Você ainda… Você era da Alba."},
        {"id": "pergunta", "speaker": "Sálvia", "text": "Vinte anos. E você continua comendo, dormindo, subindo em telhado. Como?", "choices": [
          {"text": "Quem era a Alba?", "next": "ouvir_alba"},
          {"text": "Ela escreveu que ele lia.", "next": "ouvir_cartas", "conditions": [{"flag": "forja_arquivo"}]},
          {"text": "Você chegou tarde. Eu também.", "next": "ouvir_tarde", "conditions": [{"flag": "forja_moldes"}]},
          {"text": "Você calou gente por uma pessoa.", "next": "confrontar"}
        ]}
      ]
    },
    {
      "id": "ouvir_alba",
      "manual": true,
      "lines": [
        {"speaker": "Sálvia", "gesture": "Ela passa a mão nas costas do gato, do pescoço até o rabo, uma vez.", "text": "Minha irmã. Era aprendiz de sineira. Subia a escada da Torre de dois em dois degraus."},
        {"id": "subir", "speaker": "Sálvia", "text": "Você vai subir até a Torre, não vai?", "choices": [
          {"text": "Vou. Venha também.", "next": "despedida"},
          {"text": "Vou.", "next": "despedida"}
        ]}
      ],
      "intents": [{"type": "story_choice", "flag": "ouviu_salvia_2"}]
    },
    {
      "id": "ouvir_cartas",
      "manual": true,
      "lines": [
        {"speaker": "Sálvia", "gesture": "Ela fica parada, a mão a um palmo do gato, sem encostar.", "text": "Ela dizia isso para me irritar. E ele lia mesmo. Mapa de vento, de cabeça para baixo."},
        {"id": "subir", "speaker": "Sálvia", "text": "Você vai subir até a Torre, não vai?", "choices": [
          {"text": "Vou. Venha também.", "next": "despedida"},
          {"text": "Vou.", "next": "despedida"}
        ]}
      ],
      "intents": [{"type": "story_choice", "flag": "ouviu_salvia_2"}]
    },
    {
      "id": "ouvir_tarde",
      "manual": true,
      "lines": [
        {"speaker": "Sálvia", "gesture": "Pela primeira vez ela olha direto para você. A sombra continua olhando o sino.", "text": "Então você sabe. A corda fica mais pesada a cada ano."},
        {"id": "subir", "speaker": "Sálvia", "text": "Você vai subir até a Torre, não vai?", "choices": [
          {"text": "Vou. Venha também.", "next": "despedida"},
          {"text": "Vou.", "next": "despedida"}
        ]}
      ],
      "intents": [{"type": "story_choice", "flag": "ouviu_salvia_2"}]
    },
    {
      "id": "confrontar",
      "manual": true,
      "lines": [
        {"speaker": "Sálvia", "gesture": "Ela se levanta. O gato desce da barra do manto e volta para a pedra.", "text": "Calei sinos. As pessoas vão acordar numa manhã boa. Não vão sentir falta de nada."},
        {"id": "subir", "speaker": "Sálvia", "text": "Você vai subir até a Torre, não vai?", "choices": [
          {"text": "Vou. Venha também.", "next": "despedida"},
          {"text": "Vou.", "next": "despedida"}
        ]}
      ]
    },
    {
      "id": "despedida",
      "manual": true,
      "lines": [
        {"speaker": "Sálvia", "gesture": "O segundo toque termina. Ela fecha os olhos até o som acabar de todo.", "text": "Esse eu deixei passar. O último, não sei."},
        {"speaker": "Sálvia", "gesture": "Ela sobe pelo caminho de cinzas aberto pela Garça. A sombra vai atrás, um passo atrasada.", "text": "Lá em cima é sempre de manhã. Venha cedo.", "choices": [
          {"text": "Deixar ela ir.", "next": "_fim"}
        ]}
      ],
      "intents": [{"type": "talk_npc", "npc": "salvia"}]
    }
  ]
}
```

O que o exemplo mostra:
- Três falas de escuta, duas delas só para quem fez uma das escolhas da Forja. Todas gravam a mesma marca `ouviu_salvia_2`.
- O confronto não grava marca e não é punido na cena. A diferença só aparece no jardim do capítulo 12.
- A fala de Anil usa `speaker_id` para trocar o retrato sem trocar o arquivo.
- Todo ramo volta à mesma pergunta e à mesma despedida, então o roteiro não se multiplica.
- O tópico `despedida` envia `talk_npc`, que a missão M10 pode usar como passo.

## Glossário de fala

| Use | Evite |
|---|---|
| acalmar, libertar | matar, destruir |
| toque, primeiro toque, segundo toque | badalada (só em gesto) |
| eco | clone, fantasma |
| a maré levou | morreu (nunca dito em cena) |
| Retornante | um Retornante, uma Retornante |
| a Ordem | os vilões |
| o escuro, o eclipse | trevas |
