@abstract
extends Control

signal exit_availability_changed(can_exit: bool)
signal balance_presented(amount: int)

const Wallet = preload("res://game/player_wallet.gd")
var wallet: Wallet

@abstract func try_leave() -> bool
