extends SceneTree
func _init():
	for k in ["city", "euro", "towers"]:
		var openl := []
		for nm in Props.names(k):
			var m := Props.mesh(k, nm)
			if m == null: continue
			var area := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]  # +X -X +Z -Z +Y -Y
			for si in m.get_surface_count():
				var arr := m.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var n := idx.size() if idx.size() > 0 else v.size()
				for t in range(0, n, 3):
					var a := v[idx[t]] if idx.size() > 0 else v[t]
					var b := v[idx[t+1]] if idx.size() > 0 else v[t+1]
					var c := v[idx[t+2]] if idx.size() > 0 else v[t+2]
					var cr := (b - a).cross(c - a)
					var ar := cr.length() * 0.5
					if ar <= 0.0: continue
					var nn := cr.normalized()
					if nn.x > 0.7: area[0] += ar
					elif nn.x < -0.7: area[1] += ar
					elif nn.z > 0.7: area[2] += ar
					elif nn.z < -0.7: area[3] += ar
					elif nn.y > 0.7: area[4] += ar
					elif nn.y < -0.7: area[5] += ar
			var sz := m.get_aabb().size
			# Fassadenfläche je Seite gegen erwartete Fläche (Breite x Höhe)
			var miss := []
			var exp := [sz.z * sz.y, sz.z * sz.y, sz.x * sz.y, sz.x * sz.y]
			var lab := ["+X", "-X", "+Z", "-Z"]
			for d in 4:
				if area[d] < exp[d] * 0.35: miss.append(lab[d])
			if area[4] < sz.x * sz.z * 0.3: miss.append("Dach %d/%d/%d" % [int(area[4]), int(area[5]), int(sz.x * sz.z)])
			if not miss.is_empty(): openl.append(nm + str(miss))
		print(k, " offen: ", openl.size(), "/", Props.names(k).size(), " ", openl)
	quit()
