extends "res://tests/test_case.gd"

func _play(sim: BreedChallengeSim) -> bool:
	for tick in 1900:
		var held := sim.bar+sim.bar_velocity*.25 < sim.face+sim.face_velocity*.15
		sim.advance(1.0/60,held)
		if sim.state == BreedChallengeSim.State.SUCCESS: return true
		if sim.state == BreedChallengeSim.State.FAILED: return false
	return false

func test_all_grades_motion_bounds_and_feasible_control() -> void:
	for own in 5:
		for other in 5:
			for seed_value in 4:
				var sim := BreedChallengeSim.new(own,other,"test-%d-%d-%d"%[own,other,seed_value])
				check_near(sim.bar_length,[.24,.28,.32,.36,.40][own],.00001)
				var success := false
				for tick in 1900:
					var previous := sim.face
					sim.advance(1.0/60,sim.bar+sim.bar_velocity*.25<sim.face+sim.face_velocity*.15)
					check(sim.face>=.05 and sim.face<=.95,"target stays inside track")
					check(absf(sim.face-previous)<=.625/60+.00001,"no teleporting target")
					check(sim.bar>=sim.bar_length/2-.00001 and sim.bar<=1-sim.bar_length/2+.00001,"bar stays within track")
					if sim.state == BreedChallengeSim.State.SUCCESS: success = true; break
					if sim.state == BreedChallengeSim.State.FAILED: break
				# A broad bar must remain practical even against the fastest profile.
				if own==4: check(success,"mythical applicant can track target grade %d"%other)

func test_fixed_step_frame_rate_independence() -> void:
	var results := []
	for fps in [30,60,120]:
		var sim := BreedChallengeSim.new(2,4,"same-input")
		for frame in fps*10:
			sim.advance(1.0/fps,int(frame/(fps/2))%2==0)
		results.append([sim.bar,sim.face,sim.progress,sim.state,sim.rng.s])
	for result in results.slice(1):
		for i in 3: check_near(result[i],results[0][i],.000001)
		check_eq(result[3],results[0][3])
		check_eq(result[4],results[0][4])

func test_pause_cancel_and_no_input_failure() -> void:
	var sim := BreedChallengeSim.new(0,4,"pause")
	for tick in 100: sim.advance(1.0/60,true)
	sim.pause()
	var before := [sim.bar,sim.face,sim.progress,sim.elapsed,sim.rng.s]
	for tick in 600: sim.advance(1.0/60,true)
	check_eq([sim.bar,sim.face,sim.progress,sim.elapsed,sim.rng.s],before)
	sim.resume()
	check_eq(sim.state,BreedChallengeSim.State.READY)
	sim.cancel()
	sim.advance(1,false)
	check_eq(sim.state,BreedChallengeSim.State.CANCELLED)
	var idle := BreedChallengeSim.new(0,4,"no-input")
	for tick in 1900: idle.advance(1.0/60,false)
	check_eq(idle.state,BreedChallengeSim.State.FAILED)

func test_external_pair_gate_cancel_success_and_single_commit() -> void:
	var g := GameState.new(GameState.MemoryStorage.new())
	g.clock = func(): return 2000000000000.0
	g.new_game()
	var own: Dictionary = g.cat(g.mine[0])
	var target := g.make_founder("challenge-target",{"sex":"F"})
	g.npcs[0]["cats"].append(target["id"])
	g.save()
	var before := g.export_save()
	check(g.do_breed(own["id"],target["id"]).has("error"),"direct external breeding is blocked")
	var attempt := g.begin_breed_challenge(own["id"],target["id"])
	check(attempt.has("sim"),"eligible external pair starts challenge")
	g.cancel_breed_challenge()
	check_eq(g.export_save(),before,"cancel spends nothing and changes no cooldowns")
	attempt = g.begin_breed_challenge(own["id"],target["id"])
	check(_play(attempt["sim"]),"real simulation can authorize breeding")
	check(not g.breed_challenge_passed(g.mine[2],target["id"]),"success is bound to its exact pair")
	check(g.do_breed(own["id"],target["id"]).has("kitten"),"success creates kitten")
	var count := g.mine.size()
	check(g.do_breed(own["id"],target["id"]).has("error"),"replayed success cannot breed twice")
	check_eq(g.mine.size(),count)

func test_recheck_capacity_and_female_applicant_role() -> void:
	var g := GameState.new(GameState.MemoryStorage.new())
	g.new_game()
	var own: Dictionary = g.cat(g.mine[1])
	var target := g.make_founder("external-male",{"sex":"M"})
	g.npcs[0]["cats"].append(target["id"])
	var attempt := g.begin_breed_challenge(target["id"],own["id"])
	check_eq(attempt.get("own"),own["id"],"applicant need not be father")
	check_eq(attempt.get("target"),target["id"])
	check(_play(attempt["sim"]),"female applicant can complete challenge")
	while g.mine.size()<6: g.mine.append(g.make_founder("extra")["id"])
	var count := g.mine.size()
	check(g.do_breed(target["id"],own["id"]).has("error"),"capacity is checked again after success")
	check_eq(g.mine.size(),count)
	check(not g.breed_challenge_passed(target["id"],own["id"]),"invalidated result is discarded")
