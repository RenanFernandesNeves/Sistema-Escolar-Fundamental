USE sistema_escolar;

DROP VIEW IF EXISTS vw_lista_chamada;
CREATE VIEW vw_lista_chamada AS
SELECT t.id_turma, t.nome AS turma, t.serie, t.ano,
       m.id_matricula, a.ra, a.nome AS aluno
FROM MATRICULA m
JOIN ALUNO a ON a.ra = m.ra
JOIN TURMA t ON t.id_turma = m.id_turma
WHERE m.status = 'ativa';

DROP VIEW IF EXISTS vw_declaracao_matricula;
CREATE VIEW vw_declaracao_matricula AS
SELECT a.ra, a.nome AS aluno, a.data_nascimento,
       m.id_matricula, m.status, m.data AS data_matricula,
       t.nome AS turma, t.serie, t.ano, al.data_inicio, al.data_fim
FROM ALUNO a
JOIN MATRICULA m ON m.ra = a.ra
JOIN TURMA t ON t.id_turma = m.id_turma
JOIN ANO_LETIVO al ON al.ano = t.ano;

DROP VIEW IF EXISTS vw_historico_escolar;
CREATE VIEW vw_historico_escolar AS
SELECT a.ra, a.nome AS aluno, t.ano, t.serie, t.nome AS turma,
       m.id_matricula, m.status, m.resultado_final,
       d.nome AS disciplina, rd.media_final,
       rd.situacao AS situacao_disciplina
FROM ALUNO a
JOIN MATRICULA m ON m.ra = a.ra
JOIN TURMA t ON t.id_turma = m.id_turma
LEFT JOIN RESULTADO_DISCIPLINA rd ON rd.id_matricula = m.id_matricula
LEFT JOIN DISCIPLINA d ON d.id_disciplina = rd.id_disciplina;

DROP VIEW IF EXISTS vw_boletim;
CREATE VIEW vw_boletim AS
SELECT m.id_matricula, a.ra, a.nome AS aluno, t.ano, t.nome AS turma,
       d.nome AS disciplina,
       MAX(CASE WHEN n.bimestre = 1 THEN n.valor END) AS nota_bim1,
       MAX(CASE WHEN n.bimestre = 2 THEN n.valor END) AS nota_bim2,
       MAX(CASE WHEN n.bimestre = 3 THEN n.valor END) AS nota_bim3,
       MAX(CASE WHEN n.bimestre = 4 THEN n.valor END) AS nota_bim4,
       ROUND(AVG(n.valor), 2) AS media_parcial
FROM MATRICULA m
JOIN ALUNO a ON a.ra = m.ra
JOIN TURMA t ON t.id_turma = m.id_turma
JOIN OFERTA o ON o.id_turma = t.id_turma
JOIN DISCIPLINA d ON d.id_disciplina = o.id_disciplina
LEFT JOIN NOTA n
       ON n.id_matricula = m.id_matricula
      AND n.id_disciplina = d.id_disciplina
GROUP BY m.id_matricula, a.ra, a.nome, t.ano, t.nome, d.id_disciplina, d.nome;

DROP VIEW IF EXISTS vw_frequencia_percentual;
CREATE VIEW vw_frequencia_percentual AS
SELECT m.id_matricula, a.ra, a.nome AS aluno, t.id_turma,
       COALESCE(dias.dias_letivos, 0) AS dias_letivos,
       COALESCE(pres.presencas, 0) AS presencas,
       COALESCE(totalfaltas.faltas, 0) AS faltas,
       CASE WHEN COALESCE(dias.dias_letivos, 0) = 0 THEN NULL
            ELSE ROUND(COALESCE(pres.presencas, 0) * 100.0 / dias.dias_letivos, 2)
       END AS percentual_presenca
FROM MATRICULA m
JOIN ALUNO a ON a.ra = m.ra
JOIN TURMA t ON t.id_turma = m.id_turma
LEFT JOIN (
    SELECT m2.id_turma, COUNT(DISTINCT f.data) AS dias_letivos
    FROM MATRICULA m2
    JOIN FREQUENCIA f ON f.id_matricula = m2.id_matricula
    GROUP BY m2.id_turma
) dias ON dias.id_turma = t.id_turma
LEFT JOIN (
    SELECT id_matricula, SUM(situacao = 'presente') AS presencas
    FROM FREQUENCIA GROUP BY id_matricula
) pres ON pres.id_matricula = m.id_matricula
LEFT JOIN (
    SELECT id_matricula, SUM(situacao = 'ausente') AS faltas
    FROM FREQUENCIA GROUP BY id_matricula
) totalfaltas ON totalfaltas.id_matricula = m.id_matricula;

DROP VIEW IF EXISTS vw_oferta_turma;
CREATE VIEW vw_oferta_turma AS
SELECT o.id_oferta, t.id_turma, t.nome AS turma, t.serie, t.ano,
       d.id_disciplina, d.nome AS disciplina,
       p.id_professor, p.nome AS professor
FROM OFERTA o
JOIN TURMA t ON t.id_turma = o.id_turma
JOIN DISCIPLINA d ON d.id_disciplina = o.id_disciplina
JOIN PROFESSOR p ON p.id_professor = o.id_professor;

DROP VIEW IF EXISTS vw_pendencias_cadastrais;
CREATE VIEW vw_pendencias_cadastrais AS
SELECT 'aluno sem matrícula' AS tipo_pendencia,
       CAST(a.ra AS CHAR) AS identificador,
       a.nome AS descricao
FROM ALUNO a
LEFT JOIN MATRICULA m ON m.ra = a.ra
WHERE m.id_matricula IS NULL
UNION ALL
SELECT 'aluno sem responsável', CAST(a.ra AS CHAR), a.nome
FROM ALUNO a
LEFT JOIN ALUNO_RESPONSAVEL ar ON ar.ra = a.ra
WHERE ar.ra IS NULL
UNION ALL
SELECT 'responsável sem aluno', r.cpf_responsavel, r.nome
FROM RESPONSAVEL r
LEFT JOIN ALUNO_RESPONSAVEL ar ON ar.cpf_responsavel = r.cpf_responsavel
WHERE ar.ra IS NULL
UNION ALL
SELECT 'turma sem oferta', CAST(t.id_turma AS CHAR), t.nome
FROM TURMA t
LEFT JOIN OFERTA o ON o.id_turma = t.id_turma
WHERE o.id_oferta IS NULL
UNION ALL
SELECT 'ano letivo sem turma', CAST(al.ano AS CHAR), CAST(al.ano AS CHAR)
FROM ANO_LETIVO al
LEFT JOIN TURMA t ON t.ano = al.ano
WHERE t.id_turma IS NULL;
