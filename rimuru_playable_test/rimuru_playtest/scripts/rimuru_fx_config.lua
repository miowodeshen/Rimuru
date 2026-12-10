-- 美术快速入口：后续替换斩杀提示时只需改这里和对应 prefab。
-- DEVOUR_READY_PREFAB 指向 scripts/prefabs/rimuru_devour_ready_fx.lua。
return {
    HEALTHBAR_RANGE = 24,
    HEALTHBAR_WIDTH = 100,
    HEALTHBAR_HEIGHT = 10,
    HEALTHBAR_WORLD_OFFSET = Vector3(0, 3, 0),
    DEVOUR_READY_PREFAB = "rimuru_devour_ready_fx",
    DEVOUR_READY_SCALE = 1.15,
    DEVOUR_READY_COLOUR = { 0.2, 0.85, 1, 0.9 },
}
