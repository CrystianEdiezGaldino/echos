extends TestCase
## O adaptador de resumo só abre a tela quando há etapa ou item com nome. Resumos vazios (concessões de
## entrada, etapa sem nome) não cobrem a cena; o diário não mostra linhas vazias.


func test_empty_summaries_do_not_open_the_screen() -> void:
	check(not RewardSummaryBridge.has_news({"grants": [{"id": "bussola"}], "rewards": [], "stages": []}),
		"concessão de entrada sem etapa não abre a tela")
	check(not RewardSummaryBridge.has_news({"stages": [{}]}), "etapa sem nome não abre a tela")


func test_named_stage_or_item_opens_and_journal_skips_blank_lines() -> void:
	var data := {"stages": [{"stage": "M03"}, {}], "rewards": [{"id": "lamina"}]}
	check(RewardSummaryBridge.has_news(data), "etapa com nome abre a tela")
	var text := RewardSummaryBridge.journal_text(data)
	check_eq(text, "Etapa concluída: M03\nItem recebido: lamina", "diário sem linhas vazias")
	check_eq(RewardSummaryBridge.journal_text({}), RewardSummaryBridge.EMPTY_LINE, "diário vazio tem linha padrão")
