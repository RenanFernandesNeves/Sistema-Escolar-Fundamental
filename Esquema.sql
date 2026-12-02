CREATE DATABASE IF NOT EXISTS sistema_escolar
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE sistema_escolar;

CREATE TABLE ALUNO (
    ra INT NOT NULL,
    nome VARCHAR(200) NOT NULL,
    endereco VARCHAR(600) NOT NULL,
    data_nascimento DATE NOT NULL,
    CONSTRAINT pk_aluno PRIMARY KEY (ra)
) ENGINE=InnoDB;

CREATE TABLE RESPONSAVEL (
    cpf_responsavel VARCHAR(11) NOT NULL,
    nome VARCHAR(200) NOT NULL,
    telefone VARCHAR(20) NOT NULL,
    email VARCHAR(400) NOT NULL,
    CONSTRAINT pk_responsavel PRIMARY KEY (cpf_responsavel)
) ENGINE=InnoDB;

CREATE TABLE DISCIPLINA (
    id_disciplina INT NOT NULL,
    nome VARCHAR(100) NOT NULL,
    CONSTRAINT pk_disciplina PRIMARY KEY (id_disciplina),
    CONSTRAINT uq_disciplina_nome UNIQUE (nome)
) ENGINE=InnoDB;

CREATE TABLE PROFESSOR (
    id_professor INT NOT NULL,
    nome VARCHAR(200) NOT NULL,
    cpf VARCHAR(11) NOT NULL,
    telefone VARCHAR(20) NOT NULL,
    email VARCHAR(400) NOT NULL,
    CONSTRAINT pk_professor PRIMARY KEY (id_professor),
    CONSTRAINT uq_professor_cpf UNIQUE (cpf),
    CONSTRAINT uq_professor_email UNIQUE (email)
) ENGINE=InnoDB;

CREATE TABLE ANO_LETIVO (
    ano INT NOT NULL,
    data_inicio DATE NOT NULL,
    data_fim DATE NOT NULL,
    CONSTRAINT pk_ano_letivo PRIMARY KEY (ano)
) ENGINE=InnoDB;

CREATE TABLE TURMA (
    id_turma INT NOT NULL,
    nome VARCHAR(200) NOT NULL,
    serie INT NOT NULL,
    ano INT NOT NULL,
    CONSTRAINT pk_turma PRIMARY KEY (id_turma),
    CONSTRAINT ck_turma_serie CHECK (serie BETWEEN 1 AND 9),
    CONSTRAINT fk_turma_ano
        FOREIGN KEY (ano) REFERENCES ANO_LETIVO (ano)
) ENGINE=InnoDB;

CREATE TABLE ALUNO_RESPONSAVEL (
    ra INT NOT NULL,
    cpf_responsavel VARCHAR(11) NOT NULL,
    CONSTRAINT pk_aluno_responsavel PRIMARY KEY (ra, cpf_responsavel),
    CONSTRAINT fk_aluno_responsavel_aluno
        FOREIGN KEY (ra) REFERENCES ALUNO (ra),
    CONSTRAINT fk_aluno_responsavel_responsavel
        FOREIGN KEY (cpf_responsavel)
        REFERENCES RESPONSAVEL (cpf_responsavel)
) ENGINE=InnoDB;

CREATE TABLE MATRICULA (
    id_matricula INT NOT NULL,
    status VARCHAR(7) NOT NULL,
    data DATE NOT NULL,
    resultado_final VARCHAR(9),
    ra INT NOT NULL,
    id_turma INT NOT NULL,
    CONSTRAINT pk_matricula PRIMARY KEY (id_matricula),
    CONSTRAINT ck_matricula_status
        CHECK (status IN ('ativa', 'inativa')),
    CONSTRAINT ck_matricula_resultado
        CHECK (resultado_final IS NULL
               OR resultado_final IN ('aprovado', 'reprovado')),
    CONSTRAINT fk_matricula_aluno
        FOREIGN KEY (ra) REFERENCES ALUNO (ra),
    CONSTRAINT fk_matricula_turma
        FOREIGN KEY (id_turma) REFERENCES TURMA (id_turma)
) ENGINE=InnoDB;

CREATE TABLE FREQUENCIA (
    id_frequencia INT NOT NULL,
    data DATE NOT NULL,
    situacao VARCHAR(8) NOT NULL,
    id_matricula INT NOT NULL,
    CONSTRAINT pk_frequencia PRIMARY KEY (id_frequencia),
    CONSTRAINT ck_frequencia_situacao
        CHECK (situacao IN ('presente', 'ausente')),
    CONSTRAINT fk_frequencia_matricula
        FOREIGN KEY (id_matricula) REFERENCES MATRICULA (id_matricula)
) ENGINE=InnoDB;

CREATE TABLE NOTA (
    id_nota INT NOT NULL,
    bimestre INT NOT NULL,
    valor DECIMAL(5,2) NOT NULL,
    id_matricula INT NOT NULL,
    id_disciplina INT NOT NULL,
    CONSTRAINT pk_nota PRIMARY KEY (id_nota),
    CONSTRAINT ck_nota_bimestre CHECK (bimestre BETWEEN 1 AND 4),
    CONSTRAINT fk_nota_matricula
        FOREIGN KEY (id_matricula) REFERENCES MATRICULA (id_matricula),
    CONSTRAINT fk_nota_disciplina
        FOREIGN KEY (id_disciplina) REFERENCES DISCIPLINA (id_disciplina)
) ENGINE=InnoDB;

CREATE TABLE RESULTADO_DISCIPLINA (
    id_resultado_disciplina INT NOT NULL,
    media_final DECIMAL(5,2) NOT NULL,
    situacao VARCHAR(9) NOT NULL,
    id_disciplina INT NOT NULL,
    id_matricula INT NOT NULL,
    CONSTRAINT pk_resultado_disciplina PRIMARY KEY (id_resultado_disciplina),
    CONSTRAINT ck_resultado_disciplina_situacao
        CHECK (situacao IN ('aprovado', 'reprovado')),
    CONSTRAINT uq_resultado_disciplina UNIQUE (id_disciplina, id_matricula),
    CONSTRAINT fk_resultado_disciplina_disciplina
        FOREIGN KEY (id_disciplina) REFERENCES DISCIPLINA (id_disciplina),
    CONSTRAINT fk_resultado_disciplina_matricula
        FOREIGN KEY (id_matricula) REFERENCES MATRICULA (id_matricula)
) ENGINE=InnoDB;

CREATE TABLE OFERTA (
    id_oferta INT NOT NULL,
    id_turma INT NOT NULL,
    id_professor INT NOT NULL,
    id_disciplina INT NOT NULL,
    CONSTRAINT pk_oferta PRIMARY KEY (id_oferta),
    CONSTRAINT uq_oferta_turma_disciplina UNIQUE (id_turma, id_disciplina),
    CONSTRAINT fk_oferta_turma
        FOREIGN KEY (id_turma) REFERENCES TURMA (id_turma),
    CONSTRAINT fk_oferta_professor
        FOREIGN KEY (id_professor) REFERENCES PROFESSOR (id_professor),
    CONSTRAINT fk_oferta_disciplina
        FOREIGN KEY (id_disciplina) REFERENCES DISCIPLINA (id_disciplina)
) ENGINE=InnoDB;

SHOW TABLES;
