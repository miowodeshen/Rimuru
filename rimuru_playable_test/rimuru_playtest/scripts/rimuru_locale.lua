local english = require "rimuru_locale_en"
for chinese, translation in pairs(require "rimuru_locale_en_overrides") do
    english[chinese] = translation
end
return function(chinese)
    return TUNING.RIMURU_LANGUAGE == "en" and english[chinese] or chinese
end
