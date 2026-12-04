# ROTEIRO DE DEFESA PRÁTICA E ARGUIÇÃO INDIVIDUAL (BANCA A3)

Guia direto para a apresentação de 15 a 20 minutos e para o sorteio de perguntas individuais (**Sistema de Prontuário Médico — Clínica SaúdeDigital**).

---

## 1. ROTEIRO DE APRESENTAÇÃO (15 A 20 MINUTOS)

### Parte 1 — Contextualização e DER (4 min)
1. **Cenário Escolhido:** Sistema de Prontuário Médico Eletrônico da Clínica SaúdeDigital.
2. **Explicação rápida das 7 tabelas e da Normalização (3FN):**
   - **1FN:** Endereço do paciente dividido em campos simples (`logradouro`, `numero`, `bairro`, `cidade`, `uf`, `cep`) e criação da tabela `telefone_paciente` para permitir mais de um telefone por paciente.
   - **2FN:** Criação da tabela `prescricao_item` separada de `prontuario`, evitando repetir os dados do prontuário para cada medicamento receitado.
   - **3FN:** Criação da tabela `especialidade` separada de `medico`, evitando dependência transitiva (`id_medico -> id_especialidade -> nome_especialidade`).

### Parte 2 — Demonstração do Banco no VirtualBox e Workbench (4 min)
1. Mostrar a VM no **Oracle VM VirtualBox** com o serviço `mariadb` / `mysql` ativo.
2. No **MySQL Workbench** (ou **DBeaver**), mostrar o banco `saudedigital_prontuario` com as 7 tabelas e rodar as consultas do arquivo `sql/03_dql_consultas_estrategicas.sql`.

### Parte 3 — Demonstração da Aplicação CRUD em Streamlit (7 min)
1. **Aba 1 — Consulta (Read):** Filtrar e abrir um Prontuário Médico (mostrando sinais vitais, alerta de alergias, CID-10 e medicamentos prescritos), além de filtrar consultas e médicos.
2. **Aba 2 — Inserção (Create):** Cadastrar um paciente, agendar uma consulta e emitir um prontuário eletrônico para essa consulta.
3. **Aba 3 — Exclusão/Inativação (Delete):** Demonstrar a inativação lógica (`UPDATE ativo = 0`) e a exclusão física (`DELETE FROM consulta`).
4. **Aba 4 — Indicadores (DQL):** Mostrar a tabela agregada por especialidade (`LEFT JOIN`, `GROUP BY`, `COUNT`, `AVG`).

---

## 2. RESPOSTAS CURTAS PARA PERGUNTAS DA BANCA

1. **Por que a tabela `telefone_paciente` foi separada de `paciente`?**
   - Porque um paciente pode ter mais de um telefone (celular, residencial, emergência), o que é um atributo multivalorado. Para atender à **1ª Forma Normal (1FN)**, criamos uma tabela própria com chave estrangeira `id_paciente`.

2. **Por que `prescricao_item` foi separado de `prontuario`?**
   - Para atender à **2ª Forma Normal (2FN)** e representar a relação $1:N$: um prontuário pode ter vários medicamentos prescritos sem repetir a anamnese e o CID-10 em várias linhas.

3. **Por que `especialidade` foi separada de `medico`?**
   - Para atender à **3ª Forma Normal (3FN)**, eliminando a dependência transitiva: o nome e a sigla da especialidade dependem do código da especialidade, e não diretamente do médico.

4. **Por que a relação entre `consulta` e `prontuario` é 1:1?**
   - Porque cada consulta realizada gera um único prontuário consolidado, garantido pela restrição `UNIQUE (id_consulta)` na tabela `prontuario`.
