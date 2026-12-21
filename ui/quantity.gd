extends HBoxContainer

signal changed(amount:int)
var amount:=1
var maximum:=1
var less:Button
var more:Button
var all:Button
var counter:=Label.new()

func build(host):
	less=host.button("−",func(): set_amount(amount-1))
	more=host.button("+",func(): set_amount(amount+1))
	all=host.button("Макс.",func(): set_amount(maximum))
	counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	counter.add_theme_font_size_override("font_size",19)
	counter.custom_minimum_size.x=65
	for control in [less,counter,more,all]:
		if control is Button: control.custom_minimum_size.x=58
		add_child(control)

func reset(limit:int):
	maximum=maxi(1,limit)
	set_amount(1)

func set_amount(value:int):
	amount=clampi(value,1,maximum)
	counter.text="× %d"%amount
	less.disabled=amount<=1
	more.disabled=amount>=maximum
	all.disabled=more.disabled
	changed.emit(amount)
