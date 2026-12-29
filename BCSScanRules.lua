BCS = BCS or {}

function BCS:ReadRangedCritLine(text, rangedSlot)
	local patterns = self.L
	local _, _, value = string.find(text, patterns["Equip: Improves your chance to get a critical strike with missile weapons by (%d)%%."])
	if not value then
		_, _, value = string.find(text, patterns["Equip: Improves your chance to get a critical strike by (%d)%%."])
	end
	if not value then
		_, _, value = string.find(text, patterns["%+(%d+)%% Critical Strike"])
	end
	if not value and rangedSlot then
		local line = string.lower(text)
		_, _, value = string.find(line, "(%d+%.?%d*)%%%s*ranged%s+crit")
		if not value then _, _, value = string.find(line, "ranged%s+crit[%a%s:]-%+?(%d+%.?%d*)%%") end
		if not value then _, _, value = string.find(line, "ranged%s+crit[%a%s]-by%s+(%d+%.?%d*)%%") end
		if not value and string.find(line, "scope", 1, true) then
			_, _, value = string.find(line, "(%d+%.?%d*)%%%s*crit")
			if not value then _, _, value = string.find(line, "crit[%a%s:]-%+?(%d+%.?%d*)%%") end
		end
	end
	-- Keep the original generic tooltip wording for non-ranged slots as well.
	if not value then _, _, value = string.find(text, "%+(%d+)%% Ranged Crit") end
	return tonumber(value)
end

-- Octo tooltip variants supplemented by Shikawa's talent data. Restrict each
-- pattern to its class so a shared phrase cannot apply another class's effect.
local accent = {
	["à"]="a", ["â"]="a", ["é"]="e", ["è"]="e", ["ê"]="e",
	["î"]="i", ["ô"]="o", ["ù"]="u", ["û"]="u", ["ç"]="c",
}
local function FoldText(text)
	text = string.gsub(text, "’", "'")
	text = string.gsub(text, " ", " ")
	text = string.gsub(text, " ", " ")
	return string.lower(string.gsub(text, "[\195][\128-\191]", function(letter) return accent[letter] or letter end))
end

local talentRules = {
	ROGUE = {
		{ "increases your chance to hit with melee and ranged attacks by (%d+)%%", "hit" },
		{ "^increases your critical strike chance by (%d+)%%", "ranged_crit" },
		{ "causes your attacks to ignore (%d+) of your target's armor", "armor_pen" },
		{ "^augmente vos chances d'infliger un coup critique de (%d+) ?%%", "ranged_crit" },
		{ "permet a vos attaques d'ignorer (%d+) points d'armure de votre cible", "armor_pen" },
	},
	WARRIOR = {
		{ "your chance to hit with your offhand weapon by (%d+)%%", "offhand_hit" },
		{ "et de (%d+) ?%% vos chances de toucher avec cette arme", "offhand_hit" },
	},
	HUNTER = {
		{ "increases your parry chance and attack speed by (%d+)%%", "haste" },
		{ "augmente de (%d+) ?%% vos chances de parade et votre vitesse d'attaque", "haste" },
	},
	MAGE = {
		{ "chance to hit with wands by %d+%% and (%d+)%%", "wand_hit" },
		{ "reduces your target's resistance to all your spells by (%d+)", "spell_pen" },
		{ "reduit de (%d+) la resistance de votre cible a tous les types de magie", "spell_pen" },
		{ "et de (%d+) ?%% vos degats et vos chances de toucher avec les baguettes", "wand_hit" },
	},
	PRIEST = {
		{ "chance to hit with wands and bows by %d+%% and (%d+)%%", "wand_hit" },
		{ "increases your total intellect by %d+%% and your spell casting speed by (%d+)%%", "spell_haste" },
		{ "votre intelligence totale et de (%d+) ?%% votre vitesse d'incantation", "spell_haste" },
		{ "et de (%d+) ?%% vos degats et vos chances de toucher avec les baguettes", "wand_hit" },
	},
	SHAMAN = {
		{ "critical strike chance of your instant cast spells by (%d+)%%", "shaman_instant_spells" },
		{ "augmente de (%d+) ?%% les chances de coup critique de vos sorts instantanes", "shaman_instant_spells" },
	},
}

function BCS:ReadAdditionalTalentText(class, text, bonuses, spellBonuses)
	local rules = talentRules[class]
	if not rules then return end
	text = FoldText(text)
	for _, rule in ipairs(rules) do
		local _, _, amount = string.find(text, rule[1])
		if amount then
			local key = rule[2]
			local values = key == "shaman_instant_spells" and spellBonuses or bonuses
			values[key] = values[key] + tonumber(amount)
		end
	end
end

function BCS:RankInScan(talents, englishName, icon)
	local rankByName, rankByIcon, iconMatches = nil, nil, 0
	local expected = "interface\\icons\\" .. icon
	for _, talent in ipairs(talents) do
		if talent.name == englishName then rankByName = talent.rank end
		if talent.icon and string.lower(talent.icon) == expected then
			rankByIcon = talent.rank
			iconMatches = iconMatches + 1
		end
	end
	if iconMatches == 1 then return rankByIcon end
	return rankByName or 0
end
