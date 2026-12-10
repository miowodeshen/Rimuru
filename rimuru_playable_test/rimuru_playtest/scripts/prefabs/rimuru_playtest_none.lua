local assets =
{
	Asset( "ANIM", "anim/rimuru_playtest.zip" ),
	Asset( "ANIM", "anim/rimuru_newart.zip" ),
	Asset( "ANIM", "anim/ghost_rimuru_playtest_build.zip" ),
}

local skins =
{
	normal_skin = TUNING.RIMURU_ART_STYLE == "newart" and "rimuru_newart" or "rimuru_playtest",
	ghost_skin = "ghost_rimuru_playtest_build",
}

return CreatePrefabSkin("rimuru_playtest_none",
{
	base_prefab = "rimuru_playtest",
	type = "base",
	assets = assets,
	skins = skins, 
	skin_tags = {"RIMURU_PLAYTEST", "CHARACTER", "BASE"},
	build_name_override = TUNING.RIMURU_ART_STYLE == "newart" and "rimuru_newart" or "rimuru_playtest",
	rarity = "Character",
})
