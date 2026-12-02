USE sistema_escolar;

DROP PROCEDURE IF EXISTS sp_fechar_ano_letivo;
DROP PROCEDURE IF EXISTS sp_fechar_matricula;
DROP PROCEDURE IF EXISTS sp_registrar_frequencia_turma;
DROP PROCEDURE IF EXISTS sp_lancar_nota;
DROP PROCEDURE IF EXISTS sp_alterar_status_matricula;
DROP PROCEDURE IF EXISTS sp_matricular_aluno;
DROP PROCEDURE IF EXISTS sp_vincular_responsavel;
DROP PROCEDURE IF EXISTS sp_cadastrar_aluno;

DELIMITER //

CREATE PROCEDURE sp_cadastrar_aluno(
    IN p_ra INT,
    IN p_nome VARCHAR(200),
    IN p_endereco VARCHAR(600),
    IN p_data_nascimento DATE,
    IN p_cpf_responsavel VARCHAR(11),
    IN p_nome_responsavel VARCHAR(200),
    IN p_telefone_responsavel VARCHAR(20),
    IN p_email_responsavel VARCHAR(400)
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_cpf_responsavel NOT REGEXP '^[0-9]{11}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CPF deve conter 11 numeros';
    END IF;

    START TRANSACTION;
    INSERT INTO ALUNO (ra, nome, endereco, data_nascimento)
    VALUES (p_ra, p_nome, p_endereco, p_data_nascimento);

    SELECT COUNT(*) INTO v_existe
    FROM RESPONSAVEL WHERE cpf_responsavel = p_cpf_responsavel;

    IF v_existe = 0 THEN
        INSERT INTO RESPONSAVEL
            (cpf_responsavel, nome, telefone, email)
        VALUES
            (p_cpf_responsavel, p_nome_responsavel,
             p_telefone_responsavel, p_email_responsavel);
    END IF;

    INSERT INTO ALUNO_RESPONSAVEL (ra, cpf_responsavel)
    VALUES (p_ra, p_cpf_responsavel);
    COMMIT;
END//

CREATE PROCEDURE sp_vincular_responsavel(
    IN p_ra INT,
    IN p_cpf_responsavel VARCHAR(11),
    IN p_nome_responsavel VARCHAR(200),
    IN p_telefone_responsavel VARCHAR(20),
    IN p_email_responsavel VARCHAR(400)
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_cpf_responsavel NOT REGEXP '^[0-9]{11}$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CPF deve conter 11 numeros';
    END IF;

    START TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM ALUNO WHERE ra = p_ra) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aluno nao encontrado';
    END IF;

    SELECT COUNT(*) INTO v_existe
    FROM RESPONSAVEL WHERE cpf_responsavel = p_cpf_responsavel;

    IF v_existe = 0 THEN
        INSERT INTO RESPONSAVEL
            (cpf_responsavel, nome, telefone, email)
        VALUES
            (p_cpf_responsavel, p_nome_responsavel,
             p_telefone_responsavel, p_email_responsavel);
    END IF;

    INSERT INTO ALUNO_RESPONSAVEL (ra, cpf_responsavel)
    VALUES (p_ra, p_cpf_responsavel);
    COMMIT;
END//

CREATE PROCEDURE sp_matricular_aluno(
    IN p_id_matricula INT,
    IN p_ra INT,
    IN p_id_turma INT,
    IN p_data DATE
)
BEGIN
    DECLARE v_ano INT;
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;
    DECLARE v_vagas INT DEFAULT 0;
    DECLARE v_ativas_ano INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    IF NOT EXISTS (
        SELECT 1 FROM ALUNO_RESPONSAVEL WHERE ra = p_ra
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aluno sem responsavel vinculado';
    END IF;

    SELECT t.ano, a.data_inicio, a.data_fim
      INTO v_ano, v_inicio, v_fim
    FROM TURMA t
    JOIN ANO_LETIVO a ON a.ano = t.ano
    WHERE t.id_turma = p_id_turma
    FOR UPDATE;

    IF p_data < v_inicio OR p_data > v_fim THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data fora do ano letivo';
    END IF;

    SELECT COUNT(*) INTO v_vagas
    FROM MATRICULA
    WHERE id_turma = p_id_turma AND status = 'ativa';

    IF v_vagas >= 30 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Turma sem vagas';
    END IF;

    SELECT COUNT(*) INTO v_ativas_ano
    FROM MATRICULA m
    JOIN TURMA t ON t.id_turma = m.id_turma
    WHERE m.ra = p_ra AND t.ano = v_ano AND m.status = 'ativa';

    IF v_ativas_ano > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aluno ja possui matricula ativa neste ano';
    END IF;

    INSERT INTO MATRICULA
        (id_matricula, status, data, resultado_final, ra, id_turma)
    VALUES
        (p_id_matricula, 'ativa', p_data, NULL, p_ra, p_id_turma);
    COMMIT;
END//

CREATE PROCEDURE sp_alterar_status_matricula(
    IN p_id_matricula INT,
    IN p_novo_status VARCHAR(10)
)
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_turma INT;
    DECLARE v_ano INT;
    DECLARE v_vagas INT DEFAULT 0;
    DECLARE v_ativas INT DEFAULT 0;

    IF p_novo_status NOT IN ('ativa', 'inativa', 'transferida') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status invalido';
    END IF;

    SELECT m.status, m.id_turma, t.ano
      INTO v_status, v_turma, v_ano
    FROM MATRICULA m
    JOIN TURMA t ON t.id_turma = m.id_turma
    WHERE m.id_matricula = p_id_matricula;

    IF v_status = 'transferida' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula transferida nao pode ser reativada';
    END IF;

    IF p_novo_status = 'ativa' AND v_status <> 'ativa' THEN
        SELECT COUNT(*) INTO v_vagas FROM MATRICULA
        WHERE id_turma = v_turma AND status = 'ativa';

        SELECT COUNT(*) INTO v_ativas
        FROM MATRICULA m JOIN TURMA t ON t.id_turma = m.id_turma
        WHERE m.ra = (SELECT ra FROM MATRICULA WHERE id_matricula = p_id_matricula)
          AND t.ano = v_ano AND m.status = 'ativa';

        IF v_vagas >= 30 OR v_ativas > 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nao foi possivel reativar a matricula';
        END IF;
    END IF;

    UPDATE MATRICULA SET status = p_novo_status
    WHERE id_matricula = p_id_matricula;
END//

CREATE PROCEDURE sp_lancar_nota(
    IN p_id_professor INT,
    IN p_id_nota INT,
    IN p_id_matricula INT,
    IN p_id_disciplina INT,
    IN p_bimestre INT,
    IN p_valor DECIMAL(5,2),
    OUT p_operacao VARCHAR(10)
)
BEGIN
    DECLARE v_turma INT;
    DECLARE v_status VARCHAR(10);
    DECLARE v_resultado VARCHAR(9);
    DECLARE v_id_nota INT;

    IF p_bimestre NOT BETWEEN 1 AND 4 OR p_valor NOT BETWEEN 0 AND 10 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bimestre ou nota invalida';
    END IF;

    SELECT id_turma, status, resultado_final
      INTO v_turma, v_status, v_resultado
    FROM MATRICULA WHERE id_matricula = p_id_matricula;

    IF v_status <> 'ativa' OR v_resultado IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula nao esta aberta';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM OFERTA
        WHERE id_turma = v_turma
          AND id_disciplina = p_id_disciplina
          AND id_professor = p_id_professor
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Professor nao leciona esta disciplina nesta turma';
    END IF;

    SELECT id_nota INTO v_id_nota
    FROM NOTA
    WHERE id_matricula = p_id_matricula
      AND id_disciplina = p_id_disciplina
      AND bimestre = p_bimestre
    LIMIT 1;

    IF v_id_nota IS NULL THEN
        INSERT INTO NOTA
            (id_nota, bimestre, valor, id_matricula, id_disciplina)
        VALUES
            (p_id_nota, p_bimestre, p_valor, p_id_matricula, p_id_disciplina);
        SET p_operacao = 'incluida';
    ELSE
        UPDATE NOTA SET valor = p_valor WHERE id_nota = v_id_nota;
        SET p_operacao = 'atualizada';
    END IF;
END//

CREATE PROCEDURE sp_registrar_frequencia_turma(
    IN p_id_professor INT,
    IN p_id_turma INT,
    IN p_data DATE,
    IN p_matriculas_ausentes JSON,
    OUT p_total_registros INT
)
BEGIN
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;
    DECLARE v_ano INT;
    DECLARE v_max INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF NOT EXISTS (
        SELECT 1 FROM OFERTA
        WHERE id_turma = p_id_turma AND id_professor = p_id_professor
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Professor nao leciona nesta turma';
    END IF;

    SELECT t.ano, a.data_inicio, a.data_fim
      INTO v_ano, v_inicio, v_fim
    FROM TURMA t JOIN ANO_LETIVO a ON a.ano = t.ano
    WHERE t.id_turma = p_id_turma;

    IF p_data < v_inicio OR p_data > v_fim THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data fora do ano letivo';
    END IF;

    IF EXISTS (
        SELECT 1 FROM MATRICULA m
        JOIN FREQUENCIA f ON f.id_matricula = m.id_matricula
        WHERE m.id_turma = p_id_turma AND f.data = p_data
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Chamada ja registrada para esta turma nesta data';
    END IF;

    IF JSON_TYPE(p_matriculas_ausentes) <> 'ARRAY' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A lista de ausentes deve ser um array JSON';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM JSON_TABLE(p_matriculas_ausentes, '$[*]'
             COLUMNS (id_matricula INT PATH '$')) j
        LEFT JOIN MATRICULA m
          ON m.id_matricula = j.id_matricula
         AND m.id_turma = p_id_turma
         AND m.status = 'ativa'
        WHERE m.id_matricula IS NULL
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ha matricula ausente que nao pertence a turma';
    END IF;

    START TRANSACTION;
    SELECT COALESCE(MAX(id_frequencia), 0) INTO v_max FROM FREQUENCIA;

    INSERT INTO FREQUENCIA (id_frequencia, data, situacao, id_matricula)
    SELECT v_max + ROW_NUMBER() OVER (ORDER BY m.id_matricula),
           p_data,
           IF(JSON_CONTAINS(
                COALESCE(p_matriculas_ausentes, JSON_ARRAY()),
                CAST(m.id_matricula AS JSON), '$'
           ), 'ausente', 'presente'),
           m.id_matricula
    FROM MATRICULA m
    WHERE m.id_turma = p_id_turma AND m.status = 'ativa';

    SET p_total_registros = ROW_COUNT();
    COMMIT;
END//

CREATE PROCEDURE sp_fechar_matricula(
    IN p_id_matricula INT,
    OUT p_resultado_final VARCHAR(9)
)
BEGIN
    DECLARE v_frequencia DECIMAL(5,2);
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_completas INT DEFAULT 0;
    DECLARE v_disciplina INT;
    DECLARE v_media DECIMAL(5,2);
    DECLARE v_fim INT DEFAULT 0;
    DECLARE cur CURSOR FOR
        SELECT id_disciplina
        FROM OFERTA
        WHERE id_turma = (SELECT id_turma FROM MATRICULA WHERE id_matricula = p_id_matricula);
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fim = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    IF NOT EXISTS (
        SELECT 1 FROM MATRICULA
        WHERE id_matricula = p_id_matricula
          AND status = 'ativa' AND resultado_final IS NULL
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula nao esta aberta para fechamento';
    END IF;

    SET v_frequencia = fn_percentual_presenca(p_id_matricula);

    IF v_frequencia IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nao ha frequencias registradas';
    END IF;

    IF v_frequencia < 25.00 THEN
        UPDATE MATRICULA
        SET status = 'inativa', resultado_final = 'reprovado'
        WHERE id_matricula = p_id_matricula;
        SET p_resultado_final = 'reprovado';
        COMMIT;
    ELSE
        SELECT COUNT(*) INTO v_total
        FROM OFERTA
        WHERE id_turma = (SELECT id_turma FROM MATRICULA WHERE id_matricula = p_id_matricula);

        OPEN cur;
        loop_disc: LOOP
            FETCH cur INTO v_disciplina;
            IF v_fim = 1 THEN LEAVE loop_disc; END IF;

            SET v_media = fn_media_final(p_id_matricula, v_disciplina);
            IF v_media IS NULL THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existem notas incompletas';
            END IF;

            INSERT INTO RESULTADO_DISCIPLINA
                (id_resultado_disciplina, media_final, situacao, id_disciplina, id_matricula)
            SELECT COALESCE(MAX(id_resultado_disciplina), 0) + 1,
                   v_media, fn_situacao_disciplina(v_media),
                   v_disciplina, p_id_matricula
            FROM RESULTADO_DISCIPLINA;
        END LOOP;
        CLOSE cur;

        SET p_resultado_final = fn_resultado_final(p_id_matricula);
        IF p_resultado_final IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nao foi possivel calcular o resultado final';
        END IF;

        UPDATE MATRICULA
        SET resultado_final = p_resultado_final
        WHERE id_matricula = p_id_matricula;
        COMMIT;
    END IF;
END//

CREATE PROCEDURE sp_fechar_ano_letivo(
    IN p_ano INT,
    OUT p_total_fechadas INT,
    OUT p_total_pendentes INT
)
BEGIN
    DECLARE v_id_matricula INT;
    DECLARE v_fim INT DEFAULT 0;
    DECLARE v_resultado VARCHAR(9);
    DECLARE cur CURSOR FOR
        SELECT m.id_matricula
        FROM MATRICULA m
        JOIN TURMA t ON t.id_turma = m.id_turma
        WHERE t.ano = p_ano
          AND m.status = 'ativa'
          AND m.resultado_final IS NULL;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fim = 1;

    SET p_total_fechadas = 0;
    SET p_total_pendentes = 0;
    OPEN cur;

    loop_matriculas: LOOP
        FETCH cur INTO v_id_matricula;
        IF v_fim = 1 THEN LEAVE loop_matriculas; END IF;

        BEGIN
            DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
                SET p_total_pendentes = p_total_pendentes + 1;

            CALL sp_fechar_matricula(v_id_matricula, v_resultado);
            SET p_total_fechadas = p_total_fechadas + 1;
        END;
    END LOOP;

    CLOSE cur;
END//

DELIMITER ;
