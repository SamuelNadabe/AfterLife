class_name Weapon extends Item

@export var ammo: int = 0:
	set(value):
		if value == ammo: return
		ammo = clampi(ammo, 0, max_mag_ammo)
@export var max_mag_ammo: int = 12:
	set(value):
		if value == max_mag_ammo: return
		max_mag_ammo = maxi(0, max_mag_ammo)
@export var mag_count: int = 32	:
	set(value):
		if value == mag_count: return
		mag_count = maxi(0, mag_count)

func shoot() -> void:
	if ammo > 0: ammo -= 1
	
func reload() -> void:
	if mag_count > 0:
		mag_count -= 1
		ammo = max_mag_ammo
