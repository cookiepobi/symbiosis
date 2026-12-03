class_name DexCatalogue
extends RefCounted
static var previews := {}

static func keys() -> Array:
	var result := []
	for id in Genetics.PHENOTYPE_ORDER:
		if id == "calico":
			for pattern in 3: result.append("calico:"+str(pattern))
		else: result.append(id)
	result.append_array(CatEngine.SPECIAL_KEYS)
	for costume in Genetics.COSTUMES: result.append("costume:"+costume)
	return result

static func preview(key: String) -> Dictionary:
	if previews.has(key): return previews[key]
	var id := "calico" if key.begins_with("calico:") else key
	var samples := {"black":"BBDDss","black_bicolor":"BBDDSs","chocolate":"bbDDss","chocolate_bicolor":"bbDDSs","blue":"BBddss","blue_bicolor":"BBddSs","lilac":"bbddss","lilac_bicolor":"bbddSs","white":"BBDDSS","cheese":"BBDDss","calico":"BBDDSs","siamese":"BBDDss","ragdoll":"BBDDSs"}
	var genome := Genetics.normalize(Genetics.parse_genotype(samples.get(id,"BBDDss")),"F")
	if id == "cheese": genome["O"] = ["O","O"]
	if id == "calico": genome["O"] = ["O","o"]
	if id in ["siamese","ragdoll"]: genome["C"] = ["cs","cs"]
	var cat := CatEngine.finalize_cat({"id":"preview:"+key,"seed":"dex:"+key,"name":"미발견","sex":"F","genome":genome,"body":{"whisker":.5,"ear":.5,"face":.5,"bulk":.5},"personality":0,"birthTime":0.0,"lastBreedAt":-1e15,"fatherId":null,"motherId":null,"chubby":false,"calicoPattern":int(key.get_slice(":",1)) if key.begins_with("calico:") else 0,"special":key if key in CatEngine.SPECIAL_KEYS else null,"costume":key.get_slice(":",1) if key.begins_with("costume:") else null})
	previews[key] = cat
	return cat

static func entries(game: GameState) -> Array:
	var result := []
	for key in keys():
		var known := game.dex.has(key)
		var cat = game.cat(game.dex[key]["catId"]) if known else preview(key)
		if cat == null: cat = preview(key); known = false
		var costume: bool = key.begins_with("costume:")
		var label: String = CatEngine.costume_name(key.get_slice(":",1)) if costume else CatEngine.phenotype_name(preview(key))
		if key.begins_with("calico:"): label += " · %d" % (int(key.get_slice(":",1))+1)
		result.append({"k":key,"c":cat,"known":known,"costume":costume,"label":label,"grade":int(preview(key)["grade"])})
	return result
