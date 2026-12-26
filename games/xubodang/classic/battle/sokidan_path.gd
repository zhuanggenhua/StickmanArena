extends RefCounted
## Literal 240 Hz trajectory from remaining/sokidan.js. Drawing is separate.


static func solve(s: Dictionary, time: float) -> Dictionary:
	var dir: float = 1.0 if s.target >= s.x else -1.0
	var hits: Array[Dictionary] = []
	var commands: Array[Dictionary] = []
	var trail: Array[Dictionary] = []
	var p := Vector2(s.x + dir * 50.0, s.y - 66.0)
	var v := Vector2(dir, 0)
	var pending: Dictionary = {}
	var turn: Dictionary = {}
	var leg: String = "strike"
	var aim := Vector2.ZERO
	var misses: int = 0
	var done: bool = false
	var last_hit: float = -10.0
	var victim: Vector2 = foe(s, 1.0, hits, dir)
	pending = command(.96, "strike", victim + Vector2(-dir*12,-65), p)
	commands.append(pending)
	trail.append({"p":p,"at":1.0})
	var slots: Array[Vector2] = [Vector2(85,-16),Vector2(-100,-160),Vector2(110,-155),Vector2(-116,-120),Vector2(-125,-65)]
	var at: float = 1.0
	while at < time - 1e-8:
		var step: float = minf(1.0/240.0, time-at)
		var next: float = at + step
		if not pending.is_empty() and at >= pending.activate - 1e-8:
			leg = pending.kind
			aim = pending.to
			turn = {"at":at,"from":v.angle()}
			pending = {}
			trail.clear()
		if not turn.is_empty():
			var delta: float = wrapf((aim-p).angle()-float(turn.from),-PI,PI)
			var u: float = smoothstep(0.0,1.0,(at-float(turn.at))/.022)
			v = Vector2.from_angle(float(turn.from) + delta*u)
			if u == 1.0:
				turn = {}
				trail.clear()
		var np: Vector2 = p + v * 2500.0 * step
		var f: Vector2 = foe(s,next,hits,dir)
		var before: Vector2 = foe(s,at,hits,dir)
		if not done and pending.is_empty() and leg == "strike" and s.mode != "miss" and at-last_hit > .06:
			var block: bool = s.mode == "block"
			var offset := Vector2(-dir*(34.0 if block else 12.0),-53.0 if block else -65.0)
			var radius := Vector2(42,48) if block else Vector2(29,29)
			var a: Vector2 = (p-before-offset)/radius
			var d: Vector2 = (np-f-offset)/radius-a
			var aa: float = d.length_squared()
			var bb: float = 2.0*a.dot(d)
			var cc: float = a.length_squared()-1.0
			var discriminant: float = bb*bb-4.0*aa*cc
			var u: float = 0.0 if cc <= 0.0 else (-bb-sqrt(discriminant))/(2.0*aa) if aa > 0.0 and discriminant >= 0.0 else INF
			if u >= 0.0 and u <= 1.0:
				var when: float = at + step*u
				var point: Vector2 = p.lerp(np,u)
				hits.append({"at":when,"p":point+v*14.0,"angle":v.angle(),"dx":v.x})
				last_hit = when
				if block:
					p = point
					break
				if hits.size() == 6:
					done = true
					leg = "exit"
					v = Vector2(dir,0)
				else:
					var q: Vector2 = slots[hits.size()-1]
					pending = command(when,"position",Vector2(f.x+dir*q.x,maxf(78.0,f.y+q.y)),p)
					commands.append(pending)
		p = np
		at = next
		trail.append({"p":p,"at":at})
		while trail.size() > 1 and float(trail[0].at) < at-.075: trail.pop_front()
		if not done and pending.is_empty() and turn.is_empty() and leg == "position":
			if (aim-p).dot(v) < 8.0:
				pending = command(at,"strike",foe(s,at,hits,dir)+Vector2(-dir*12,-65),p)
				commands.append(pending)
		elif not done and pending.is_empty() and turn.is_empty() and leg == "strike" and hits.size() < 6 and s.mode != "miss":
			if (aim-p).dot(v) < -42.0 and at-last_hit > .1 and misses < 1:
				misses += 1
				pending = command(at,"strike",foe(s,at,hits,dir)+Vector2(-dir*12,-65),p)
				commands.append(pending)
		if p.x < -110.0 or p.x > 1070.0 or p.y < -90.0 or p.y > 470.0: break
	return {"p":p,"v":v,"hits":hits,"commands":commands,"trail":trail,"foe":foe(s,time,hits,dir),"dir":dir,"release":1.0}


static func command(at: float, kind: String, to: Vector2, from: Vector2) -> Dictionary:
	var d: Vector2 = to-from
	var pose: String = ("up" if d.y < 0.0 else "down") if absf(d.y) > absf(d.x)*.45 else "cast"
	return {"at":at,"activate":at+.04,"kind":kind,"to":to,"v":d.normalized(),"pose":pose}


static func foe(s: Dictionary, at: float, hits: Array[Dictionary], dir: float) -> Vector2:
	var p := Vector2(s.target,s.y)
	if hits.is_empty():
		if s.targetMotion == "jump": p.y -= 94.0*sin(PI*clampf((at-.95)/1.12,0,1))
		if s.targetMotion == "run": p.x += dir*46.0*sin(maxf(0.0,at-.8)*4.0)
		if s.mode == "miss": p.y -= 92.0*sin(PI*clampf((at-1.0+.18)/.9,0,1))
	else:
		p.y -= 57.0*sin(PI*clampf((at-float(hits[0].at))/1.75,0,1))
		for hit: Dictionary in hits:
			var a: float = at-float(hit.at)
			if a >= 0.0:
				p.x += float(hit.dx)*9.0*(1.0-exp(-a/.025))*exp(-a/.32)
				p.y -= 5.0*(1.0-exp(-a/.025))*exp(-a/.25)
		if hits.size() == 6: p.x += dir*60.0*(1.0-exp(-(at-float(hits[5].at))/.14))
	return p
