extends RefCounted
## 收件箱只保留当前回合，演出期间只接受下一回合。第一个合法槽位不可覆盖。
enum Receipt { IGNORED, INVALID, ACCEPTED }
var _pending := ""


func receive(packet: Dictionary, match_id: String, player_id: String, actor: String, expected: int) -> Receipt:
	if match_id.is_empty() or player_id.is_empty() or packet.get("matchId") != match_id or packet.get("id") != player_id:
		return Receipt.IGNORED
	if not _pending.is_empty() or packet.get("turn", 0) != expected:
		return Receipt.IGNORED
	_pending = DuelData.skill_at(actor, int(packet.get("key", 0)), int(packet.get("index", 0)))
	return Receipt.INVALID if _pending.is_empty() else Receipt.ACCEPTED


func take() -> String:
	var action := _pending
	_pending = ""
	return action
