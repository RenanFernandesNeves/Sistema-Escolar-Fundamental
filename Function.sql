USE sistema_escolar;

DROP FUNCTION IF EXISTS fn_resultado_final;
DROP FUNCTION IF EXISTS fn_situacao_disciplina;
DROP FUNCTION IF EXISTS fn_percentual_presenca;
DROP FUNCTION IF EXISTS fn_media_final;

DELIMITER //

CREATE FUNCTION fn_media_final(
    p_id_matricula INT,
    p_id_disciplina INT
) RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_qtd INT DEFAULT 0;
    DECLARE v_media DECIMAL(5,2);

    SELECT COUNT(DISTINCT bimestre), ROUND(SUM(valor) / 4, 2)
      INTO v_qtd, v_media
    FROM NOTA
    WHERE id_matricula = p_id_matricula
      AND id_disciplina = p_id_disciplina;

    IF v_qtd < 4 THEN
        RETURN NULL;
    END IF;
    RETURN v_media;
END//

CREATE FUNCTION fn_percentual_presenca(
    p_id_matricula INT
) RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_turma INT;
    DECLARE v_dias INT DEFAULT 0;
    DECLARE v_presencas INT DEFAULT 0;

    SELECT id_turma INTO v_turma
    FROM MATRICULA
    WHERE id_matricula = p_id_matricula;

    SELECT COUNT(DISTINCT f.data) INTO v_dias
    FROM MATRICULA m
    JOIN FREQUENCIA f ON f.id_matricula = m.id_matricula
    WHERE m.id_turma = v_turma;

    SELECT COUNT(*) INTO v_presencas
    FROM FREQUENCIA
    WHERE id_matricula = p_id_matricula
      AND situacao = 'presente';

    IF v_dias = 0 THEN
        RETURN NULL;
    END IF;
    RETURN ROUND(v_presencas * 100.0 / v_dias, 2);
END//

CREATE FUNCTION fn_situacao_disciplina(
    p_media DECIMAL(5,2)
) RETURNS VARCHAR(9)
DETERMINISTIC
BEGIN
    IF p_media IS NULL THEN
        RETURN NULL;
    ELSEIF p_media >= 6.00 THEN
        RETURN 'aprovado';
    END IF;
    RETURN 'reprovado';
END//

CREATE FUNCTION fn_resultado_final(
    p_id_matricula INT
) RETURNS VARCHAR(9)
READS SQL DATA
BEGIN
    DECLARE v_presenca DECIMAL(5,2);
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_completas INT DEFAULT 0;
    DECLARE v_reprovadas INT DEFAULT 0;

    SET v_presenca = fn_percentual_presenca(p_id_matricula);

    IF v_presenca IS NULL THEN
        RETURN NULL;
    END IF;

    IF v_presenca < 75.00 THEN
        RETURN 'reprovado';
    END IF;

    SELECT COUNT(*) INTO v_total
    FROM MATRICULA m
    JOIN OFERTA o ON o.id_turma = m.id_turma
    WHERE m.id_matricula = p_id_matricula;

    SELECT COUNT(*) INTO v_completas
    FROM MATRICULA m
    JOIN OFERTA o ON o.id_turma = m.id_turma
    WHERE m.id_matricula = p_id_matricula
      AND fn_media_final(m.id_matricula, o.id_disciplina) IS NOT NULL;

    IF v_total = 0 OR v_completas < v_total THEN
        RETURN NULL;
    END IF;

    SELECT COUNT(*) INTO v_reprovadas
    FROM MATRICULA m
    JOIN OFERTA o ON o.id_turma = m.id_turma
    WHERE m.id_matricula = p_id_matricula
      AND fn_media_final(m.id_matricula, o.id_disciplina) < 6.00;

    IF v_reprovadas > 0 THEN
        RETURN 'reprovado';
    END IF;
    RETURN 'aprovado';
END//

DELIMITER ;
