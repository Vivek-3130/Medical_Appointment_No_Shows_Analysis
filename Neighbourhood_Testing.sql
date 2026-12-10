SELECT DISTINCT neighbourhood
FROM appointments
LIMIT 50;

-- Stored Procedure Testing
CALL neighbourhood_analysis("PONTAL DE CAMBURI");
