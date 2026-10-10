class_name LLMInteractionRunner
extends RefCounted

## 验桥日 LLM 交互胶水：persona 查表 → prompt 装配 → chat_completion → JSON 解析。
## persuade / qa / mentor / neighbor 四个调用点共用同一段装配；领域解析与 cheat /
## rule 兜底留在 PersuadeFlow / QaFlow / MentorFlow 与 KeyPointMatcher。
##
## _level 是 bridge_tour，对 _get_llm / _get_llm_context_builder 保持鸭子调用。

const _ChatterPromptsScript := preload("res://scripts/llm/chatter_prompts.gd")
const AIRuntimeLogScript := preload("res://scripts/config/ai_runtime_log.gd")

var _level: Node = null   # bridge_tour


func setup(level: Node) -> void:
	_level = level


## 返回 {ok, text, parsed, persona, code, error}。
## ok = chat 成功，且 required_key 非空时解析出的 JSON 含该 key。
## required_key 为空（neighbor 纯文本场景）不做 JSON 解析校验，调用方直接用 text。
func run(npc: Unit, trigger_kind: String, role: String, extra: Dictionary, opts: Dictionary, required_key: String = "") -> Dictionary:
	AIRuntimeLogScript.info("bridge_interaction.started", {
		"trigger": trigger_kind,
		"role": role,
		"unit_id": npc.unit_data.unit_id if npc != null and npc.unit_data != null else "",
		"online_ai_enabled": Settings.online_ai_enabled,
	})
	var persona: Dictionary = NpcPersonas.get_persona(npc.unit_data.unit_id, npc.unit_data.camp)
	var sys: String = _ChatterPromptsScript.build_system_prompt(
		persona,
		trigger_kind,
		_level._get_llm_context_builder().build_npc_memory_memo(npc),
		_level._get_llm_context_builder().build_bridge_context_json(npc, role)
	)
	var user: String = _ChatterPromptsScript.build_user_prompt(persona, trigger_kind, extra)
	var resp: Dictionary = await _level._get_llm().chat_completion([
		{"role": "system", "content": sys},
		{"role": "user", "content": user},
	], opts)
	var text := String(resp.get("text", ""))
	var parsed: Dictionary = DictUtil.parse_object_json(text)
	var ok := bool(resp.get("ok", false))
	if ok and not required_key.is_empty():
		ok = not parsed.is_empty() and parsed.has(required_key)
	AIRuntimeLogScript.info("bridge_interaction.completed", {
		"trigger": trigger_kind,
		"role": role,
		"unit_id": npc.unit_data.unit_id if npc != null and npc.unit_data != null else "",
		"ok": ok,
		"code": resp.get("code", "?"),
		"error": String(resp.get("error", "")).left(160),
		"text_chars": text.length(),
		"parse_valid": not parsed.is_empty(),
		"required_key": required_key,
		"required_key_present": required_key.is_empty() or parsed.has(required_key),
	})
	if not ok:
		push_warning("[LLMRunner] %s 调用失败 code=%s error=%s" % [trigger_kind, resp.get("code", "?"), resp.get("error", "?")])
	return {
		"ok": ok,
		"text": text,
		"parsed": parsed,
		"persona": persona,
		"code": resp.get("code", "?"),
		"error": resp.get("error", "?"),
	}
