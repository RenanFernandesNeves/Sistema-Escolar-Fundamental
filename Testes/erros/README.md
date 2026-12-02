# Testes de erros

| Índice | Arquivo | Erro testado | Breve explicação |
|---:|---|---|---|
| 0 | [erro0.sql](./erro0.sql) | Chave primária duplicada | Tenta cadastrar um aluno com o mesmo `ra` já existente na tabela `ALUNO`. |
| 1 | [erro1.sql](./erro1.sql) | Chave estrangeira inválida | Tenta matricular um aluno inexistente (`ra = 99999`) em uma turma. |
| 2 | [erro2.sql](./erro2.sql) | Campo obrigatório vazio | Tenta inserir um aluno sem informar o campo `nome`, definido como `NOT NULL`. |
| 3 | [erro3.sql](./erro3.sql) | Limite de série violado | Tenta cadastrar uma turma com série `10`, fora do intervalo permitido pela restrição `CHECK` (1 a 9). |
| 4 | [erro4.sql](./erro4.sql) | Limite de bimestre violado | Tenta cadastrar uma nota com bimestre `5`, fora do intervalo permitido pela restrição `CHECK` (1 a 4). |
| 5 | [erro5.sql](./erro5.sql) | Nome de disciplina duplicado | Tenta cadastrar a disciplina “Matematica”, cujo nome já foi definido como único. |
| 6 | [erro6.sql](./erro6.sql) | Oferta duplicada | Tenta oferecer a mesma disciplina duas vezes na mesma turma. |
| 7 | [erro7.sql](./erro7.sql) | Resultado duplicado | Tenta cadastrar novamente o resultado da mesma disciplina para a mesma matrícula. |
