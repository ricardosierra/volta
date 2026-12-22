class_name BonusBalance
extends Resource

## Contrato tipado dos bônus nomeados (docs/design/balance.md §6). Os defaults abaixo SÃO os
## valores do documento.

## Captura menor que esta fração do campo não rende bônus nem alimenta sequência.
@export_range(0.0, 0.1) var min_seal_fraction: float = 0.004
@export_range(0, 10000) var double_seal: int = 400
@export_range(0, 10000) var triple_seal: int = 1000
@export_range(2, 20) var claim_streak_seals: int = 5
@export_range(0, 10000) var claim_streak: int = 1500
@export_range(0, 10000) var break_streak: int = 500
@export_range(1.0, 5.0) var risk_threshold: float = 2.0
@export_range(0, 10000) var risk: int = 600
@export_range(1, 20) var close_call_cells: int = 3
@export_range(0.1, 5.0) var close_call_sec: float = 1.0
@export_range(0, 10000) var close_call: int = 400
@export_range(0.01, 1.0) var mega_seal_fraction: float = 0.08
@export_range(0, 10000) var mega_seal: int = 2000
@export_range(0, 10000) var cut: int = 800
@export_range(0, 10000) var squeeze: int = 2000
