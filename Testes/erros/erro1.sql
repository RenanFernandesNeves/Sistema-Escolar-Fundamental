-- Aluno que nao existe (chave estrangeira)

INSERT INTO MATRICULA (id_matricula, status, data, resultado_final, ra, id_turma)
VALUES (90002, 'ativa', '2026-02-02', NULL, 99999, 90001);