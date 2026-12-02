USE sistema_escolar;

CREATE INDEX idx_aluno_nome
    ON ALUNO (nome);

CREATE INDEX idx_frequencia_matricula_data
    ON FREQUENCIA (id_matricula, data);

CREATE INDEX idx_nota_matricula_disciplina_bimestre
    ON NOTA (id_matricula, id_disciplina, bimestre);

CREATE INDEX idx_matricula_turma_status
    ON MATRICULA (id_turma, status);

-- conferencia dos indices criados
SHOW INDEX FROM ALUNO;
SHOW INDEX FROM FREQUENCIA;
SHOW INDEX FROM NOTA;
SHOW INDEX FROM MATRICULA;