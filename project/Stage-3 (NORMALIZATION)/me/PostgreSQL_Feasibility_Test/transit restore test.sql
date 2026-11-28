SELECT
    current_database() AS database_name,
    (SELECT COUNT(*) FROM community) AS communities,
    (SELECT COUNT(*) FROM stop) AS stops,
    (SELECT COUNT(*) FROM community_route_stop) AS connections;