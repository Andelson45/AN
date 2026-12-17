extends "../core/servicio.gd"
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "inventory"
 db().merge({"bags": {}, "limits": {}})
func bag(id: String) -> Dictionary:
 if not db().bags.has(id): db().bags[id] = {}
 return db().bags[id]
func capacity(id: String) -> float:
 return float(db().limits.get(id, 22.0))
func set_capacity(id: String, value: float) -> void:
 db().limits[id] = maxf(0.0, value)
func weight(id: String) -> float:
 var result = 0.0
 for item in bag(id):
  result += int(bag(id)[item]) * float(engine.profile.items.get(item, {}).get("weight", 0.0))
 return result
func count(id: String, item: String) -> int:
 return int(bag(id).get(item, 0))
func can_add(id: String, item: String, amount: int) -> bool:
 return amount > 0 and engine.profile.items.has(item) and weight(id) + amount * maxf(0.0, float(engine.profile.items[item].weight)) <= capacity(id) + 0.00001
func add(id: String, item: String, amount: int) -> bool:
 if not can_add(id, item, amount): return false
 bag(id)[item] = count(id, item) + amount
 return true
func remove(id: String, item: String, amount: int) -> bool:
 if amount <= 0 or count(id, item) < amount: return false
 bag(id)[item] -= amount
 if bag(id)[item] == 0: bag(id).erase(item)
 return true
func transfer(from: String, to: String, item: String, amount: int) -> bool:
 if from == to or amount <= 0 or count(from, item) < amount or not can_add(to, item, amount): return false
 if not remove(from, item, amount): return false
 if not add(to, item, amount):
  bag(from)[item] = count(from, item) + amount
  return false
 return true
func craft(id: String, recipe_id: String) -> bool:
 var recipe: Dictionary = engine.profile.recipes.get(recipe_id, {})
 if recipe.is_empty(): return false
 var before = bag(id).duplicate(true)
 for item in recipe.inputs:
  if not remove(id, item, int(recipe.inputs[item])):
   db().bags[id] = before
   return false
 for item in recipe.output:
  if not add(id, item, int(recipe.output[item])):
   db().bags[id] = before
   return false
 return true
