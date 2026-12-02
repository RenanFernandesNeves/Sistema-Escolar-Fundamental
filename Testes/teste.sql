USE sistema_escolar;

INSERT INTO ANO_LETIVO (ano, data_inicio, data_fim)
VALUES (2026, '2026-02-02', '2026-12-18');

INSERT INTO ALUNO (ra, nome, endereco, data_nascimento)
VALUES (90001, 'Joao da Silva', 'Rua das Flores, 100', '2015-05-10');

INSERT INTO RESPONSAVEL (cpf_responsavel, nome, telefone, email)
VALUES ('12345678901', 'Maria da Silva', '12999990000', 'maria@email.com');

INSERT INTO DISCIPLINA (id_disciplina, nome)
VALUES (90001, 'Matematica');

INSERT INTO PROFESSOR (id_professor, nome, cpf, telefone, email)
VALUES (90001, 'Carlos Souza', '98765432100', '12988887777', 'carlos@email.com');

INSERT INTO TURMA (id_turma, nome, serie, ano)
VALUES (90001, '5 ano A', 5, 2026);

INSERT INTO ALUNO_RESPONSAVEL (ra, cpf_responsavel)
VALUES (90001, '12345678901');

INSERT INTO OFERTA (id_oferta, id_turma, id_professor, id_disciplina)
VALUES (90001, 90001, 90001, 90001);

INSERT INTO MATRICULA
    (id_matricula, status, data, resultado_final, ra, id_turma)
VALUES
    (90001, 'ativa', '2026-02-02', NULL, 90001, 90001);

INSERT INTO FREQUENCIA (id_frequencia, data, situacao, id_matricula)
VALUES
    (90001, '2026-02-03', 'presente', 90001),
    (90002, '2026-02-04', 'ausente', 90001);

INSERT INTO NOTA
    (id_nota, bimestre, valor, id_matricula, id_disciplina)
VALUES
    (90001, 1, 8.50, 90001, 90001),
    (90002, 2, 9.00, 90001, 90001);

INSERT INTO RESULTADO_DISCIPLINA
    (id_resultado_disciplina, media_final, situacao, id_disciplina, id_matricula)
VALUES
    (90001, 8.75, 'aprovado', 90001, 90001);

-- Consulta dos dados principais
SELECT
    a.ra,
    a.nome AS aluno,
    t.nome AS turma,
    m.status AS status_matricula
FROM ALUNO a
INNER JOIN MATRICULA m ON m.ra = a.ra
INNER JOIN TURMA t ON t.id_turma = m.id_turma;

-- Consulta de notas
SELECT
    a.nome AS aluno,
    d.nome AS disciplina,
    n.bimestre,
    n.valor
FROM NOTA n
INNER JOIN MATRICULA m ON m.id_matricula = n.id_matricula
INNER JOIN ALUNO a ON a.ra = m.ra
INNER JOIN DISCIPLINA d ON d.id_disciplina = n.id_disciplina;

-- Teste de UPDATE
UPDATE ALUNO
SET endereco = 'Rua das Flores, 150'
WHERE ra = 90001;

SELECT * FROM ALUNO WHERE ra = 90001;

-- Teste de DELETE com um registro temporario
INSERT INTO FREQUENCIA (id_frequencia, data, situacao, id_matricula)
VALUES (90003, '2026-02-05', 'presente', 90001);

DELETE FROM FREQUENCIA
WHERE id_frequencia = 90003;

SELECT * FROM FREQUENCIA WHERE id_matricula = 90001;

