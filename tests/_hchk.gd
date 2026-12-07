extends SceneTree
func _init():
	for id in 10:
		var T := Track.new(id)
		var mx := 0.0
		var sp := 0.0
		var bad := 0
		for i in T.N:
			var a := T.slope(i)
			var b := T.slope((i + 1) % T.N)
			var dd := absf(b - a)
			mx = maxf(mx, dd)
			if dd > 0.03: bad += 1
			sp += T.P[i].distance_to(T.P[(i + 1) % T.N])
		print(id, " N=", T.N, " abstand=", snappedf(sp / T.N, 0.01), " max_knick=", snappedf(mx, 0.001), " knicke>0.03=", bad)
	quit()
