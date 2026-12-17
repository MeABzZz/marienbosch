# SPDX-License-Identifier: AGPL-3.0-or-later
# Discrete zoom and changing elevation adapted from OpenSC4
# CityView/CityScene/CameraAnchor3D.gd, commit db0bf4a, OpenSC4 contributors.
# OpenCity: bounded touch pan, map-local focus, independent of original city assets.
extends Camera3D
const zoom_list = [292.0, 146.0, 73.0, 32.0, 16.0, 8.0]
const elevations = [60.0, 55.0, 50.0, 45.0, 45.0, 45.0]
var zoom := 2
var rotated := 0
var focus := Vector3(52, 0, 51)
var narrow := 1.0

func view() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = zoom_list[zoom - 1] * narrow
	var elev := deg_to_rad(elevations[zoom - 1])
	var az := deg_to_rad(67.5) + float(rotated) * PI / 2.0
	var planar := cos(elev) * 125.0
	position = focus + Vector3(sin(az) * planar, sin(elev) * 125.0, cos(az) * planar)
	look_at(focus, Vector3.UP)

func zoom_step(dir: int) -> void:
	zoom = clampi(zoom + dir, 1, 6)
	view()

func rotate_step() -> void:
	rotated = posmod(rotated + 1, 4)
	view()

func pan_pixels(delta: Vector2) -> void:
	var scale_unit := size / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var horizontal := Vector3(basis.x.x, 0, basis.x.z).normalized()
	var forward := Vector3(-basis.z.x, 0, -basis.z.z).normalized()
	focus += (-horizontal * delta.x - forward * delta.y) * scale_unit
	focus.x = clampf(focus.x, 0, 120)
	focus.z = clampf(focus.z, 0, 100)
	view()

func plane_tile(screen_pt: Vector2) -> Vector2i:
	var a := project_ray_origin(screen_pt)
	var d := project_ray_normal(screen_pt)
	var t := -a.y / d.y
	var p := a + d * t
	return Vector2i(floori(p.x), floori(p.z))
