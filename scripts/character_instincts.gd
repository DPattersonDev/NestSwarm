extends RefCounted
## Individual instincts and relationships. No rule is inherited by an entire clan.
const RULES: Dictionary = {
 "Nyzara": {
  "history": "She earned her name after tracking a rival hunter through the same tunnels for three nights. The pursuit ended without a victory, but it taught her that patience can be more dangerous than speed.",
  "preferred_factions": ["Scolyra"],
  "targeting": "Prioritizes opposing Scolyra rivals. If none are available, she hunts normally.",
  "relationship": "Nyzara sees rival Scolyra hunters as the most dangerous competition. She studies their movements and tries to remove them before they can control the field.",
  "inspiration": "Centipedes are fast, flexible predators that use venomous forcipules to subdue prey. Nyzara's patient stalking and preference for rival hunters echo that predatory focus."
 },
 "Syrra": {
  "history": "Syrra first crossed paths with Kaelor during a failed ambush. Instead of retreating, he challenged her to try again. Since then, each encounter has become a contest neither is willing to end.",
  "preferred_names": ["Kaelor"],
  "targeting": "Seeks out Kaelor whenever he is on the opposing team; otherwise chooses the nearest enemy.",
  "relationship": "Syrra and Kaelor share a dangerous courtship-rivalry. She is fascinated by his confidence and refuses to let him escape a contest on her terms.",
  "inspiration": "In some praying mantis species, courtship can be risky for males and sexual cannibalism occurs. Syrra's fixation on Kaelor borrows that unsettling natural tension as fantasy lore."
 },
 "Veyra": {
  "history": "Before she led the Vesper, Veyra and Melora survived the collapse of an old nesting chamber together. They made a promise that neither would be left behind; their later disagreements never erased it.",
  "avoided_names": ["Melora"],
  "targeting": "Avoids attacking Melora while another valid enemy remains. If Melora is the only enemy left, Veyra will fight her.",
  "relationship": "Veyra and Melora share a bond older than their disagreement over how a hive should be led. Neither wants the other dead, even when their loyalties put them on opposite sides."
 },
 "Melora": {
  "history": "Melora once defied a command to abandon an injured Veyra during a retreat. The decision saved her closest friend and cost her standing among the hive's officers. She has never regretted it.",
  "avoided_names": ["Veyra"],
  "targeting": "Avoids attacking Veyra while another valid enemy remains. If Veyra is the only enemy left, Melora will defend herself.",
  "relationship": "Melora remembers Veyra before the crown and still sees the protector beneath the commander. Their conflict is painful precisely because their respect has never disappeared."
 },
 "Velkara": {
  "history": "Velkara's pack was scattered during a coordinated assault that she believes Myraxa helped organize. She has pursued the truth ever since, though anger sometimes clouds what she remembers.",
  "preferred_names": ["Myraxa"],
  "targeting": "Prioritizes Myraxa when she is an available opponent; otherwise chooses the nearest enemy.",
  "relationship": "Velkara holds Myraxa responsible for a coordinated colony assault that scattered her pack. She treats the grudge as personal, not as hatred toward every Formicara.",
  "inspiration": "Social predators and pack hunters can recognize and remember individual rivals. Velkara's grudge is a personal memory, not a clan-wide instinct."
 },
 "Scyrix": {
  "history": "Scyrix challenged Karnyx after watching him hold a breach without yielding. What began as a test of strength became a personal measure of whether skill can overcome discipline.",
  "preferred_names": ["Karnyx"],
  "targeting": "Challenges Karnyx first when he is present, seeking the strongest defensive contest.",
  "relationship": "Scyrix considers Karnyx the perfect test of skill: a disciplined defender who refuses to be rushed. Their encounters are contests of patience against relentless pressure.",
  "inspiration": "Centipedes are active predators, while ants often defend colonies through coordinated resistance. Their imagined duel contrasts a solitary hunter with an organized defender."
 },
 "Veltrix": {
  "history": "Veltrix once spent an entire night trying to find a flaw in Brontis's shell. He found none, and the failure became an obsession: the next encounter must be different.",
  "preferred_names": ["Brontis"],
  "targeting": "Focuses Brontis when possible, trying to outlast the armored beetle's defenses.",
  "relationship": "Veltrix is convinced Brontis's armor hides a weakness. Their rivalry has become an ongoing test of persistence against endurance.",
  "inspiration": "Many beetles rely on hardened exoskeletons for protection. Veltrix's fixation on Brontis reflects a predator trying to find a way around a formidable shell."
 },
 "Mordrax": {
  "history": "Mordrax watched Tharos break formation during a skirmish and nearly expose the fighters behind him. Since then, he has treated the wasp's reckless charges as a threat that must be contained.",
  "preferred_names": ["Tharos"],
  "targeting": "Tracks Tharos first when the restless vanguard is on the opposing side.",
  "relationship": "Mordrax distrusts Tharos's habit of rushing ahead. He sees the wasp's boldness as a threat to everyone nearby and tries to end the charge before it begins.",
  "inspiration": "Centipedes are ambush-capable predators with many points of contact and rapid strikes. Mordrax's patient pursuit contrasts with Tharos's speed and impulsiveness."
 },
 "Thesira": {
  "history": "Thesira learned to recognize the moment a fighter's confidence gives way to exhaustion. She built her reputation by turning losing battles around through timely, decisive strikes.",
  "prefer_wounded": true,
  "targeting": "Prioritizes enemies below 70% health, then falls back to normal nearest-enemy targeting.",
  "relationship": "Thesira believes a wounded opponent can still be dangerous, but leaving them unchecked risks a longer fight. She acts decisively when she senses an opening.",
  "inspiration": "Predators often exploit moments when prey is weakened or distracted. Thesira's battlefield instinct is an opportunistic hunting behavior, not a clan rule."
 },
 "Vexira": {
  "history": "Vexira and Aurex once tracked the same hidden threat from opposite sides of a battlefield. Neither revealed what they had learned, and both left convinced the other had seen more.",
  "preferred_names": ["Aurex"],
  "targeting": "Targets Aurex first when available, recognizing the danger posed by a precise ranged marksman.",
  "relationship": "Vexira and Aurex are locked in a quiet contest of observation. Each knows the other can turn a small opening into a decisive advantage.",
  "inspiration": "Ant colonies use scouts and coordinated responses to locate threats. Vexira's individual strategy is to silence a dangerous observer before he can shape the fight."
 },
 "Mavros": {
  "history": "Mavros and Solvyr once followed the same distant light across the night sky, each certain it marked a safe route. Their disagreement led them into danger and became a rivalry over whose instincts should guide the swarm.",
  "preferred_names": ["Solvyr"],
  "targeting": "Seeks Solvyr first when the rival is present; otherwise selects the nearest enemy.",
  "relationship": "Mavros resents how easily Solvyr finds calm in uncertainty. Their rivalry is less hatred than a need to prove whose instincts are more reliable.",
  "inspiration": "Many moths navigate using distant light sources. Mavros's rivalry with Solvyr turns that attraction to light into a symbolic contest between two night-fliers."
 }
}

static func rule_for(character_name: String) -> Dictionary:
 return RULES.get(character_name, {})

static func targeting_text(character_name: String) -> String:
 var rule := rule_for(character_name)
 return str(rule.get("targeting", "Targets the closest living, targetable enemy."))

static func relationship_text(character_name: String) -> String:
 var rule := rule_for(character_name)
 return str(rule.get("relationship", "No defining rivalry or personal bond has been recorded."))

static func history_text(character_name: String) -> String:
 var rule := rule_for(character_name)
 return str(rule.get("history", "This character's earlier history has yet to be recorded."))

static func inspiration_text(character_name: String, faction: String) -> String:
 var rule := rule_for(character_name)
 if rule.has("inspiration"):
  return str(rule["inspiration"])
 var faction_notes: Dictionary = {
  "Vesper": "Bees and social wasps rely on chemical signals, coordinated defense, and specialized roles. Their colonies can be organized around a reproductive queen and workers.",
  "Anttalope": "Praying mantises are solitary ambush predators. Their raptorial forelegs seize prey, while camouflage and stillness help them strike at close range.",
  "Caraphex": "Many beetles protect themselves with a hardened exoskeleton; in winged beetles, the forewings form protective covers called elytra.",
  "Scolyra": "Centipedes are segmented predators that use a modified front pair of legs, called forcipules, to deliver venom and subdue prey.",
  "Formicara": "Ants are eusocial insects. Pheromone trails, cooperative brood care, and coordinated foraging let colonies act through many individuals.",
  "Lepidra": "Moths and butterflies have wings covered in tiny scales. Many moths are active at night and use celestial cues and other sensory signals to navigate."
 }
 return str(faction_notes.get(faction, "Its instincts and adaptations are shaped by its species-inspired design."))
