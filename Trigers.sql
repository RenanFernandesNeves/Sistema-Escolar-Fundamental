USE sistema_escolar;

DROP TRIGGER IF EXISTS trg_frequencia_bu;
DROP TRIGGER IF EXISTS trg_frequencia_bi;
DROP TRIGGER IF EXISTS trg_nota_bu;
DROP TRIGGER IF EXISTS trg_nota_bi;
DROP TRIGGER IF EXISTS trg_aluno_responsavel_bd;
DROP TRIGGER IF EXISTS trg_aluno_bu;
DROP TRIGGER IF EXISTS trg_matricula_bu;
DROP TRIGGER IF EXISTS trg_matricula_bi;

DELIMITER //

CREATE TRIGGER trg_matricula_bi
BEFORE INSERT ON MATRICULA
FOR EACH ROW
BEGIN
    DECLARE v_ano INT;
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;
    DECLARE v_vagas INT DEFAULT 0;
    DECLARE v_ativas INT DEFAULT 0;

    SELECT t.ano, a.data_inicio, a.data_fim
      INTO v_ano, v_inicio, v_fim
    FROM TURMA t JOIN ANO_LETIVO a ON a.ano = t.ano
    WHERE t.id_turma = NEW.id_turma;

    IF NEW.status = 'ativa' THEN
        SELECT COUNT(*) INTO v_vagas
        FROM MATRICULA
        WHERE id_turma = NEW.id_turma AND status = 'ativa';

        IF v_vagas >= 30 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Turma atingiu o limite de 30 alunos';
        END IF;

        SELECT COUNT(*) INTO v_ativas
        FROM MATRICULA m JOIN TURMA t ON t.id_turma = m.id_turma
        WHERE m.ra = NEW.ra AND t.ano = v_ano AND m.status = 'ativa';

        IF v_ativas > 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aluno ja tem matricula ativa neste ano';
        END IF;
    END IF;

    IF NEW.data < v_inicio OR NEW.data > v_fim THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data da matricula fora do ano letivo';
    END IF;

    IF NEW.resultado_final IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Resultado final deve iniciar vazio';
    END IF;
END//

CREATE TRIGGER trg_matricula_bu
BEFORE UPDATE ON MATRICULA
FOR EACH ROW
BEGIN
    DECLARE v_ano INT;
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;
    DECLARE v_vagas INT DEFAULT 0;
    DECLARE v_ativas INT DEFAULT 0;

    IF NEW.ra <> OLD.ra THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nao e permitido trocar o aluno da matricula';
    END IF;

    IF OLD.status = 'transferida' AND NEW.status <> 'transferida' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula transferida e definitiva';
    END IF;

    SELECT t.ano, a.data_inicio, a.data_fim
      INTO v_ano, v_inicio, v_fim
    FROM TURMA t JOIN ANO_LETIVO a ON a.ano = t.ano
    WHERE t.id_turma = NEW.id_turma;

    IF NEW.status = 'ativa' AND (OLD.status <> 'ativa' OR OLD.id_turma <> NEW.id_turma) THEN
        SELECT COUNT(*) INTO v_vagas
        FROM MATRICULA
        WHERE id_turma = NEW.id_turma AND status = 'ativa'
          AND id_matricula <> OLD.id_matricula;

        IF v_vagas >= 30 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Turma atingiu o limite de 30 alunos';
        END IF;

        SELECT COUNT(*) INTO v_ativas
        FROM MATRICULA m JOIN TURMA t ON t.id_turma = m.id_turma
        WHERE m.ra = NEW.ra AND t.ano = v_ano
          AND m.status = 'ativa' AND m.id_matricula <> OLD.id_matricula;

        IF v_ativas > 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Aluno ja tem matricula ativa neste ano';
        END IF;
    END IF;

    IF NEW.data < v_inicio OR NEW.data > v_fim THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data da matricula fora do ano letivo';
    END IF;
END//

CREATE TRIGGER trg_aluno_bu
BEFORE UPDATE ON ALUNO
FOR EACH ROW
BEGIN
    IF NEW.ra <> OLD.ra THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'O RA nao pode ser alterado';
    END IF;
END//

CREATE TRIGGER trg_aluno_responsavel_bd
BEFORE DELETE ON ALUNO_RESPONSAVEL
FOR EACH ROW
BEGIN
    DECLARE v_qtd_aluno INT DEFAULT 0;
    DECLARE v_qtd_responsavel INT DEFAULT 0;

    SELECT COUNT(*) INTO v_qtd_aluno
    FROM ALUNO_RESPONSAVEL WHERE ra = OLD.ra;

    SELECT COUNT(*) INTO v_qtd_responsavel
    FROM ALUNO_RESPONSAVEL WHERE cpf_responsavel = OLD.cpf_responsavel;

    IF v_qtd_aluno <= 1 OR v_qtd_responsavel <= 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nao pode remover o ultimo vinculo';
    END IF;
END//

CREATE TRIGGER trg_nota_bi
BEFORE INSERT ON NOTA
FOR EACH ROW
BEGIN
    DECLARE v_turma INT;
    DECLARE v_status VARCHAR(10);
    DECLARE v_resultado VARCHAR(9);

    SELECT id_turma, status, resultado_final
      INTO v_turma, v_status, v_resultado
    FROM MATRICULA WHERE id_matricula = NEW.id_matricula;

    IF v_status <> 'ativa' OR v_resultado IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula nao esta aberta para notas';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM OFERTA
        WHERE id_turma = v_turma AND id_disciplina = NEW.id_disciplina
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Disciplina nao ofertada para a turma';
    END IF;
END//

CREATE TRIGGER trg_nota_bu
BEFORE UPDATE ON NOTA
FOR EACH ROW
BEGIN
    DECLARE v_turma INT;
    DECLARE v_status VARCHAR(10);
    DECLARE v_resultado VARCHAR(9);

    SELECT id_turma, status, resultado_final
      INTO v_turma, v_status, v_resultado
    FROM MATRICULA WHERE id_matricula = NEW.id_matricula;

    IF v_status <> 'ativa' OR v_resultado IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula nao esta aberta para notas';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM OFERTA
        WHERE id_turma = v_turma AND id_disciplina = NEW.id_disciplina
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Disciplina nao ofertada para a turma';
    END IF;
END//

CREATE TRIGGER trg_frequencia_bi
BEFORE INSERT ON FREQUENCIA
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_resultado VARCHAR(9);
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;

    SELECT m.status, m.resultado_final, a.data_inicio, a.data_fim
      INTO v_status, v_resultado, v_inicio, v_fim
    FROM MATRICULA m
    JOIN TURMA t ON t.id_turma = m.id_turma
    JOIN ANO_LETIVO a ON a.ano = t.ano
    WHERE m.id_matricula = NEW.id_matricula;

    IF v_status <> 'ativa' OR v_resultado IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula nao esta aberta para frequencia';
    END IF;

    IF NEW.data < v_inicio OR NEW.data > v_fim THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data da frequencia fora do ano letivo';
    END IF;
END//

CREATE TRIGGER trg_frequencia_bu
BEFORE UPDATE ON FREQUENCIA
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_resultado VARCHAR(9);
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;

    SELECT m.status, m.resultado_final, a.data_inicio, a.data_fim
      INTO v_status, v_resultado, v_inicio, v_fim
    FROM MATRICULA m
    JOIN TURMA t ON t.id_turma = m.id_turma
    JOIN ANO_LETIVO a ON a.ano = t.ano
    WHERE m.id_matricula = NEW.id_matricula;

    IF v_status <> 'ativa' OR v_resultado IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Matricula nao esta aberta para frequencia';
    END IF;

    IF NEW.data < v_inicio OR NEW.data > v_fim THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data da frequencia fora do ano letivo';
    END IF;
END//

DELIMITER ;
