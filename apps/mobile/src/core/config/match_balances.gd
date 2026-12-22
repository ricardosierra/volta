class_name MatchBalances
extends RefCounted

## Os balances que uma partida usa, juntos. Os defaults tipados SÃO os valores de
## docs/design/balance.md; o ConfigService os substitui pelo que está nos `.tres`.

var runner := RunnerBalance.new()
var territory := TerritoryBalance.new()
var score := ScoreBalance.new()
var surge := SurgeBalance.new()
var backwash := BackwashBalance.new()
var bonus := BonusBalance.new()


## Um serviço não carregado devolve null; null aqui apagaria o default, então só troca o que
## existe.
static func from_service(config: ConfigService) -> MatchBalances:
	var out := MatchBalances.new()
	if config == null:
		return out
	out.runner = config.runner() if config.runner() else out.runner
	out.territory = config.territory() if config.territory() else out.territory
	out.score = config.score() if config.score() else out.score
	out.surge = config.surge() if config.surge() else out.surge
	out.backwash = config.backwash() if config.backwash() else out.backwash
	out.bonus = config.bonus() if config.bonus() else out.bonus
	return out
