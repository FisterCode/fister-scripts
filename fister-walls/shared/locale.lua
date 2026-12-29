local strings = (Locales and (Locales[Config.Locale] or Locales['en'])) or {}

-- T('key', ...) returns the text in the chosen language, filled in with any values
function T(key, ...)
    local s = strings[key] or (Locales and Locales['en'] and Locales['en'][key]) or key
    if select('#', ...) >= 1 then return s:format(...) end
    return s
end
