extends "../core/servicio.gd"
## Moneda entera, transferencias, comercio e impuestos periódicos idempotentes.
func setup(runtime: Node) -> void:
 super.setup(runtime); key = "economy"
 db().merge({"accounts": {}, "ledgers": [], "taxes": {}, "last_period": -1, "tax_collected": 0})
func open_account(id: String, initial: int = 0) -> bool:
 if id.is_empty() or db().accounts.has(id) or initial < 0: return false
 db().accounts[id] = initial
 return true
func balance(id: String) -> int:
 return int(db().accounts.get(id, 0))
func transfer(from: String, to: String, amount: int, reason: String = "transfer") -> bool:
 if not db().accounts.has(from) or not db().accounts.has(to) or amount <= 0 or from == to or balance(from) < amount: return false
 db().accounts[from] -= amount
 db().accounts[to] += amount
 db().ledgers.append({"from": from, "to": to, "amount": amount, "reason": reason, "minute": engine.state.minute})
 while db().ledgers.size() > 256: db().ledgers.pop_front()
 return true
func trade(buyer: String, seller: String, item: String, amount: int = 1, price: int = -1) -> bool:
 if price < 0: price = int(engine.profile.items.get(item, {}).get("price", -1))
 if amount <= 0 or price <= 0 or buyer == seller or not db().accounts.has(buyer) or not db().accounts.has(seller) or balance(buyer) < amount * price: return false
 var inv = engine.service("inventory")
 if not inv.transfer(seller, buyer, item, amount): return false
 if not transfer(buyer, seller, amount * price, "trade"):
  inv.transfer(buyer, seller, item, amount)
  return false
 engine.publish("trade", buyer, str(engine.agent(buyer).get("zone", "")), [buyer, seller], {"item": item, "amount": amount, "seller": seller})
 return true
func set_taxpayer(id: String, treasury: String, rate: float = -1.0) -> bool:
 if id == treasury or not db().accounts.has(id) or not db().accounts.has(treasury): return false
 if rate < 0.0: rate = float(engine.profile.tax_rate)
 db().taxes[id] = {"treasury": treasury, "rate": clampf(rate, 0.0, 1.0), "last_period": int(float(engine.state.minute) / (1440.0 * maxi(1, int(engine.profile.tax_period_days))))}
 return true
func collect(period: int) -> int:
 var total = 0
 var actual = int(float(engine.state.minute) / (1440.0 * maxi(1, int(engine.profile.tax_period_days))))
 if period > actual or period < 0: return 0
 for id in db().taxes:
  var tax: Dictionary = db().taxes[id]
  if period <= int(tax.last_period): continue
  tax.last_period = period
  var amount = int(floor(balance(id) * float(tax.rate)))
  if amount > 0 and transfer(id, tax.treasury, amount, "tax"):
   total += amount
   engine.publish("tax", id, str(engine.agent(id).get("zone", "")), [id], {"amount": amount, "treasury": tax.treasury, "period": period, "description": "Recaudación de impuestos."})
 db().tax_collected += total
 return total
func tick(_dt: float) -> void:
 var period = int(float(engine.state.minute) / (1440.0 * maxi(1, int(engine.profile.tax_period_days))))
 if period > int(db().last_period):
  db().last_period = period
  collect(period)
