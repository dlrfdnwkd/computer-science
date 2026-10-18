SELECT
    COUNT(*) AS FISH_NAME
    , fni.fish_name AS FISH_COUNT
FROM fish_info fi
JOIN fish_name_info fni ON fni.fish_type = fi.fish_type
GROUP BY fni.fish_name
ORDER BY COUNT(*) DESC;