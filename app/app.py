"""
Interface CRUD Funcional — Projeto Integrador A3
Trilha Oracle Academy: Database Design & Programming with SQL
Contexto: Sistema de Prontuário Médico Eletrônico (Clínica SaúdeDigital)

Implementa as operações exigidas no Item 2.4 do Edital:
- Consulta (Read): Filtro e exibição de médicos, consultas e prontuários;
- Inserção (Create): Cadastro de pacientes, agendamento de consultas e emissão de prontuário;
- Exclusão/Inativação (Delete): Remoção lógica (UPDATE) e física (DELETE) de agendamentos.
"""

from __future__ import annotations

from datetime import date, time
import pandas as pd
import streamlit as st

from database import DBConfig, DatabaseManager


st.set_page_config(
    page_title="SaúdeDigital — Sistema de Prontuário Médico",
    page_icon=":material/medical_information:",
    layout="wide",
)

# Estilos simples e ícones vetoriais SVG (sem uso de emojis)
st.markdown(
    """
    <style>
    .top-banner {
        background-color: #0f172a;
        border-left: 5px solid #0284c7;
        color: #ffffff;
        padding: 1.1rem 1.5rem;
        border-radius: 8px;
        margin-bottom: 1rem;
        display: flex;
        align-items: center;
        gap: 14px;
    }
    .top-banner h2 {
        margin: 0;
        font-size: 1.4rem;
        color: #ffffff;
    }
    .top-banner p {
        margin: 0.2rem 0 0 0;
        font-size: 0.9rem;
        color: #cbd5e1;
    }
    .alergia-box {
        background-color: rgba(220, 38, 38, 0.14);
        border: 1px solid rgba(239, 68, 68, 0.45);
        border-left: 4px solid #ef4444;
        color: inherit;
        padding: 0.7rem 1rem;
        border-radius: 6px;
        font-weight: 600;
        margin-bottom: 0.8rem;
        display: flex;
        align-items: center;
        gap: 8px;
    }
    .prontuario-card {
        background-color: rgba(148, 163, 184, 0.10);
        border: 1px solid rgba(148, 163, 184, 0.30);
        color: inherit;
        border-radius: 8px;
        padding: 1rem 1.15rem;
        margin-bottom: 0.8rem;
        line-height: 1.55;
    }
    </style>
    """,
    unsafe_allow_html=True,
)


def configurar_sidebar() -> DatabaseManager:
    st.sidebar.markdown("### :material/database: Conexão SGBD")
    modo = st.sidebar.radio(
        "Selecione o Banco:",
        options=[
            "SQLite Local (Espelho 3FN)",
            "MySQL / MariaDB (VM VirtualBox)",
        ],
    )

    if "MySQL" in modo:
        host = st.sidebar.text_input("Host / IP da VM", value="127.0.0.1")
        port = st.sidebar.number_input("Porta", value=3306)
        user = st.sidebar.text_input("Usuário", value="root")
        password = st.sidebar.text_input("Senha", value="root", type="password")
        database = st.sidebar.text_input("Database", value="saudedigital_prontuario")
        cfg = DBConfig(mode="mysql", host=host, port=int(port), user=user, password=password, database=database)
    else:
        cfg = DBConfig(mode="sqlite")

    db = DatabaseManager(cfg)
    ok, msg = db.test_connection()
    if ok:
        st.sidebar.success(msg, icon=":material/check_circle:")
    else:
        st.sidebar.error(msg, icon=":material/error:")

    st.sidebar.markdown("---")
    if st.sidebar.button("Restaurar Massa de Testes", icon=":material/refresh:", use_container_width=True):
        sucesso, texto = db.reset_database()
        if sucesso:
            st.sidebar.success(texto, icon=":material/check_circle:")
            st.rerun()
        else:
            st.sidebar.error(texto, icon=":material/error:")

    return db


def main() -> None:
    db = configurar_sidebar()

    # Cabeçalho com ícone SVG vetorial (sem emojis)
    st.markdown(
        """
        <div class="top-banner">
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"></path>
                <polyline points="14 2 14 8 20 8"></polyline>
                <line x1="12" y1="18" x2="12" y2="12"></line>
                <line x1="9" y1="15" x2="15" y2="15"></line>
            </svg>
            <div>
                <h2>Clínica SaúdeDigital — Sistema de Prontuário Médico (3FN)</h2>
                <p>Projeto Integrador A3 &bull; Trilha Oracle Academy: Database Design &amp; Programming with SQL</p>
            </div>
        </div>
        """,
        unsafe_allow_html=True,
    )

    aba_read, aba_create, aba_delete, aba_dql = st.tabs(
        [
            ":material/search: 1. Consulta (Read)",
            ":material/add_circle: 2. Inserção (Create)",
            ":material/delete: 3. Exclusão / Inativação (Delete)",
            ":material/analytics: 4. Indicadores Estratégicos (DQL)",
        ]
    )

    # =========================================================================
    # ABA 1: CONSULTA (READ) — PRONTUÁRIOS, CONSULTAS E MÉDICOS
    # =========================================================================
    with aba_read:
        sub_pront, sub_cons, sub_med = st.tabs(
            [
                ":material/description: Prontuários Médicos",
                ":material/calendar_month: Consultas Agendadas",
                ":material/stethoscope: Médicos e Especialidades",
            ]
        )

        # 1.1. Prontuários
        with sub_pront:
            st.markdown("#### :material/description: Consulta de Prontuários Eletrônicos")
            busca = st.text_input("Filtrar por Paciente, CID-10 ou Diagnóstico:", placeholder="Ex.: Carlos, I10, J45.0, Diabetes...")
            prontuarios, sql_pront = db.listar_prontuarios(busca)

            if prontuarios:
                df_p = pd.DataFrame(prontuarios)[
                    ["id_prontuario", "data_registro_fmt", "paciente", "medico", "especialidade", "cid10", "hipotese_diagnostica"]
                ]
                st.dataframe(df_p, use_container_width=True, hide_index=True)

                opcoes = {
                    f"Prontuário #{p['id_prontuario']} - {p['paciente']} (CID {p['cid10']})": p
                    for p in prontuarios
                }
                selecionado_lbl = st.selectbox("Visualizar detalhes do Prontuário:", list(opcoes.keys()))
                pront = opcoes[selecionado_lbl]

                st.markdown(
                    f"""
                    <div class="alergia-box">
                        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#dc2626" stroke-width="2">
                            <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"></path>
                            <line x1="12" y1="9" x2="12" y2="13"></line>
                            <line x1="12" y1="17" x2="12.01" y2="17"></line>
                        </svg>
                        Alerta de Alergias: {pront['alergias']} &nbsp;|&nbsp; Tipo Sanguíneo: {pront['tipo_sanguineo'] or '-'}
                    </div>
                    """,
                    unsafe_allow_html=True,
                )

                m1, m2, m3 = st.columns(3)
                m1.metric("Pressão Arterial", f"{pront['pressao_arterial'] or '-'} mmHg")
                m2.metric("Temperatura", f"{pront['temperatura_c'] or '-'} °C")
                m3.metric("Frequência Cardíaca", f"{pront['frequencia_cardiaca'] or '-'} bpm")

                c1, c2 = st.columns(2)
                with c1:
                    st.markdown(
                        f"""
                        <div class="prontuario-card">
                            <b>Paciente:</b> {pront['paciente']} (CPF: {pront['cpf']})<br>
                            <b>Médico:</b> {pront['medico']} (CRM {pront['crm']} - {pront['especialidade']})<br>
                            <b>Motivo da Consulta:</b> {pront['motivo_consulta']}<br><br>
                            <b>Anamnese / Evolução Clínica:</b><br>{pront['anamnese']}
                        </div>
                        """,
                        unsafe_allow_html=True,
                    )
                with c2:
                    st.markdown(
                        f"""
                        <div class="prontuario-card">
                            <b>Hipótese Diagnóstica:</b> {pront['hipotese_diagnostica']}<br>
                            <b>Código CID-10:</b> <code>{pront['cid10']}</code><br><br>
                            <b>Conduta Médica:</b><br>{pront['conduta_medica']}
                        </div>
                        """,
                        unsafe_allow_html=True,
                    )

                st.markdown("##### :material/medication: Medicamentos Prescritos (Tabela `prescricao_item` - 2FN)")
                itens = db.listar_prescricoes(int(pront["id_prontuario"]))
                if itens:
                    st.dataframe(pd.DataFrame(itens), use_container_width=True, hide_index=True)
                else:
                    st.info("Nenhum medicamento prescrito neste prontuário.", icon=":material/info:")

                with st.expander("Ver Comando SQL SELECT Executado", icon=":material/code:"):
                    st.code(sql_pront, language="sql")
            else:
                st.info("Nenhum prontuário encontrado.", icon=":material/info:")

        # 1.2. Consultas
        with sub_cons:
            st.markdown("#### :material/calendar_month: Filtro de Consultas")
            status_f = st.selectbox("Filtrar por Status:", ["TODAS", "AGENDADA", "CONCLUIDA", "CANCELADA"])
            consultas, sql_cons = db.listar_consultas(status_f)
            st.dataframe(pd.DataFrame(consultas), use_container_width=True, hide_index=True)
            with st.expander("Ver Comando SQL SELECT de Consultas", icon=":material/code:"):
                st.code(sql_cons, language="sql")

        # 1.3. Médicos
        with sub_med:
            st.markdown("#### :material/stethoscope: Filtro de Médicos por Especialidade (3FN)")
            esps = db.listar_especialidades()
            mapa_esp = {"Todas as Especialidades": None}
            for e in esps:
                mapa_esp[f"{e['nome_especialidade']} ({e['sigla']})"] = e["id_especialidade"]
            esp_lbl = st.selectbox("Especialidade:", list(mapa_esp.keys()))
            medicos, sql_med = db.listar_medicos(mapa_esp[esp_lbl])
            st.dataframe(pd.DataFrame(medicos), use_container_width=True, hide_index=True)
            with st.expander("Ver Comando SQL SELECT de Médicos", icon=":material/code:"):
                st.code(sql_med, language="sql")

    # =========================================================================
    # ABA 2: INSERÇÃO (CREATE) — PACIENTE, CONSULTA E PRONTUÁRIO
    # =========================================================================
    with aba_create:
        sub_c_pac, sub_c_cons, sub_c_pront = st.tabs(
            [
                ":material/person_add: 1. Novo Paciente",
                ":material/event_available: 2. Agendar Consulta",
                ":material/note_add: 3. Emitir Prontuário",
            ]
        )

        # 2.1. Novo Paciente
        with sub_c_pac:
            st.markdown("#### :material/person_add: Cadastro de Paciente (Endereço e Telefone em 1FN)")
            with st.form("form_paciente"):
                col1, col2, col3 = st.columns(3)
                nome_p = col1.text_input("Nome Completo *")
                cpf_p = col2.text_input("CPF (11 números) *", max_chars=11)
                nasc_p = col3.date_input("Data de Nascimento *", value=date(1985, 5, 10))

                col4, col5, col6 = st.columns(3)
                sexo_p = col4.selectbox("Sexo *", ["F", "M", "O"])
                sang_p = col5.selectbox("Tipo Sanguíneo", ["O+", "A+", "B+", "AB+", "O-", "A-", "B-", "AB-"])
                alerg_p = col6.text_input("Alergias Conhecidas", value="Nenhuma alergia relatada")

                st.markdown("**Endereço Residencial (Atributos Simples - 1FN)**")
                e1, e2, e3 = st.columns([3, 1, 2])
                logr_p = e1.text_input("Logradouro *", value="Rua das Flores")
                num_p = e2.text_input("Número *", value="100")
                bairro_p = e3.text_input("Bairro *", value="Centro")

                e4, e5, e6 = st.columns([2, 1, 2])
                cid_p = e4.text_input("Cidade *", value="São Paulo")
                uf_p = e5.text_input("UF *", value="SP", max_chars=2)
                cep_p = e6.text_input("CEP (8 números) *", value="01001000", max_chars=8)

                st.markdown("**Telefone de Contato (Tabela `telefone_paciente` - 1FN)**")
                t1, t2 = st.columns(2)
                tel_p = t1.text_input("Número de Telefone *", value="11988887777")
                tipo_t = t2.selectbox("Tipo de Telefone", ["CELULAR", "RESIDENCIAL", "EMERGENCIA"])

                if st.form_submit_button("Salvar Paciente", icon=":material/save:", type="primary"):
                    cpf_num = "".join(c for c in cpf_p if c.isdigit())
                    cep_num = "".join(c for c in cep_p if c.isdigit())
                    if not nome_p.strip() or len(cpf_num) != 11 or len(cep_num) != 8:
                        st.error("Preencha o Nome, CPF (11 dígitos) e CEP (8 dígitos).", icon=":material/error:")
                    else:
                        try:
                            novo_id, sql_log = db.cadastrar_paciente(
                                cpf=cpf_num,
                                nome_completo=nome_p.strip(),
                                data_nascimento=nasc_p.strftime("%Y-%m-%d"),
                                sexo=sexo_p,
                                tipo_sanguineo=sang_p,
                                alergias=alerg_p,
                                logradouro=logr_p,
                                numero=num_p,
                                bairro=bairro_p,
                                cidade=cid_p,
                                uf=uf_p,
                                cep=cep_num,
                                telefone=tel_p,
                                tipo_telefone=tipo_t,
                            )
                            st.success(f"Paciente cadastrado com sucesso (ID: {novo_id}).", icon=":material/check_circle:")
                            st.code(sql_log, language="sql")
                        except Exception as exc:
                            st.error(f"Erro ao salvar paciente: {exc}", icon=":material/error:")

        # 2.2. Agendar Consulta
        with sub_c_cons:
            st.markdown("#### :material/event_available: Agendar Nova Consulta")
            pacs = db.listar_pacientes()
            meds, _ = db.listar_medicos()

            with st.form("form_consulta"):
                mapa_p = {f"{p['nome_completo']} (CPF {p['cpf']})": p["id_paciente"] for p in pacs}
                mapa_m = {f"{m['medico']} - {m['especialidade']}": m["id_medico"] for m in meds}

                c1, c2 = st.columns(2)
                pac_lbl = c1.selectbox("Paciente *", list(mapa_p.keys()))
                med_lbl = c2.selectbox("Médico *", list(mapa_m.keys()))

                c3, c4, c5 = st.columns(3)
                dt_c = c3.date_input("Data *", value=date.today())
                hr_c = c4.time_input("Hora *", value=time(14, 0))
                tipo_c = c5.selectbox("Tipo de Atendimento *", ["AMBULATORIAL", "CAMPO_DOMICILIAR", "RETORNO", "URGENCIA"])

                motivo_c = st.text_input("Motivo da Consulta / Queixa Principal *", value="Avaliação clínica e renovação de receita.")

                if st.form_submit_button("Agendar Consulta", icon=":material/event_available:", type="primary"):
                    try:
                        data_hora_str = f"{dt_c.strftime('%Y-%m-%d')} {hr_c.strftime('%H:%M:%S')}"
                        id_c, sql_c = db.agendar_consulta(
                            id_paciente=int(mapa_p[pac_lbl]),
                            id_medico=int(mapa_m[med_lbl]),
                            data_hora=data_hora_str,
                            tipo_atendimento=tipo_c,
                            motivo_consulta=motivo_c,
                        )
                        st.success(f"Consulta agendada com sucesso (ID: {id_c}).", icon=":material/check_circle:")
                        st.code(sql_c, language="sql")
                    except Exception as exc:
                        st.error(f"Erro ao agendar: {exc}", icon=":material/error:")

        # 2.3. Emitir Prontuário
        with sub_c_pront:
            st.markdown("#### :material/note_add: Emitir Prontuário Médico e Prescrição (2FN)")
            cons_agendadas, _ = db.listar_consultas("AGENDADA")
            if not cons_agendadas:
                st.info("Não há consultas com status AGENDADA pendentes de prontuário.", icon=":material/info:")
            else:
                with st.form("form_prontuario"):
                    mapa_ca = {
                        f"Consulta #{c['id_consulta']} - {c['paciente']} com {c['medico']} ({c['data_hora_fmt']})": c["id_consulta"]
                        for c in cons_agendadas
                    }
                    cons_lbl = st.selectbox("Consulta Atendida *", list(mapa_ca.keys()))

                    s1, s2, s3, s4 = st.columns(4)
                    pa_p = s1.text_input("Pressão Arterial", value="120/80")
                    temp_p = s2.number_input("Temperatura (°C)", min_value=30.0, max_value=45.0, value=36.5, step=0.1)
                    fc_p = s3.number_input("Freq. Cardíaca (bpm)", min_value=20, max_value=300, value=75, step=1)
                    cid_p = s4.text_input("Código CID-10 *", value="I10")

                    hip_p = st.text_input("Hipótese Diagnóstica *", value="Hipertensão arterial essencial controlada")
                    anam_p = st.text_area("Anamnese e Exame Físico *", value="Paciente em bom estado geral, lúcido e orientado, sem queixas agudas.")
                    cond_p = st.text_area("Conduta Médica *", value="Mantida medicação de uso contínuo e orientado controle pressórico.")

                    st.markdown("**Prescrição Médica (Tabela `prescricao_item` - 2FN)**")
                    pr1, pr2, pr3 = st.columns(3)
                    med_presc = pr1.text_input("Medicamento", value="Losartana Potássica")
                    dose_presc = pr2.text_input("Dosagem", value="50 mg")
                    pos_presc = pr3.text_input("Posologia", value="1 comprimido de 12 em 12 horas")

                    if st.form_submit_button("Registrar Prontuário", icon=":material/save:", type="primary"):
                        try:
                            id_pr, sql_pr = db.registrar_prontuario(
                                id_consulta=int(mapa_ca[cons_lbl]),
                                pressao_arterial=pa_p,
                                temperatura_c=float(temp_p),
                                frequencia_cardiaca=int(fc_p),
                                anamnese=anam_p,
                                hipotese_diagnostica=hip_p,
                                cid10=cid_p,
                                conduta_medica=cond_p,
                                medicamento=med_presc,
                                dosagem=dose_presc,
                                posologia=pos_presc,
                            )
                            st.success(f"Prontuário emitido com sucesso (ID: {id_pr}).", icon=":material/check_circle:")
                            st.code(sql_pr, language="sql")
                        except Exception as exc:
                            st.error(f"Erro ao emitir prontuário: {exc}", icon=":material/error:")

    # =========================================================================
    # ABA 3: EXCLUSÃO / INATIVAÇÃO (DELETE)
    # =========================================================================
    with aba_delete:
        st.markdown("#### :material/delete: Exclusão Física (`DELETE`) ou Inativação Lógica (`UPDATE`) de Agendamentos")
        todas_c, _ = db.listar_consultas("TODAS")
        st.dataframe(pd.DataFrame(todas_c), use_container_width=True, hide_index=True)

        if todas_c:
            mapa_del = {
                f"#{c['id_consulta']} - {c['paciente']} ({c['data_hora_fmt']} | Status: {c['status_consulta']})": c["id_consulta"]
                for c in todas_c
            }
            escolha_c = st.selectbox("Selecione o agendamento:", list(mapa_del.keys()))
            col_d1, col_d2 = st.columns(2)

            with col_d1:
                if st.button("Inativar Logicamente (UPDATE ativo = 0)", icon=":material/block:", use_container_width=True):
                    sql_u = db.inativar_consulta(int(mapa_del[escolha_c]))
                    st.success("Agendamento cancelado/inativado com sucesso.", icon=":material/check_circle:")
                    st.code(sql_u, language="sql")

            with col_d2:
                if st.button("Excluir Fisicamente (DELETE FROM)", icon=":material/delete_forever:", type="primary", use_container_width=True):
                    sql_d = db.excluir_consulta_fisicamente(int(mapa_del[escolha_c]))
                    st.success("Registro removido fisicamente do banco de dados.", icon=":material/check_circle:")
                    st.code(sql_d, language="sql")

    # =========================================================================
    # ABA 4: INDICADORES ESTRATÉGICOS (DQL)
    # =========================================================================
    with aba_dql:
        st.markdown("#### :material/analytics: Consultas Estratégicas para Gestão Clínica (DQL)")
        d1, d2 = st.columns(2)
        dt_ini = d1.date_input("Data Inicial", value=date(2026, 11, 1))
        dt_fim = d2.date_input("Data Final", value=date(2026, 11, 30))

        st.markdown("##### :material/bar_chart: 1. Volume de Atendimentos por Especialidade no Período (`LEFT JOIN`, `GROUP BY`, `COUNT`, `AVG`)")
        dados_esp, sql_esp = db.dql_atendimentos_por_especialidade(
            dt_ini.strftime("%Y-%m-%d"), dt_fim.strftime("%Y-%m-%d")
        )
        st.dataframe(pd.DataFrame(dados_esp), use_container_width=True, hide_index=True)
        with st.expander("Ver Consulta SQL DQL 1", icon=":material/code:"):
            st.code(sql_esp, language="sql")

        st.markdown("##### :material/clinical_notes: 2. Produtividade Médica e Total de Prescrições (`INNER JOIN`, `LEFT JOIN`, `GROUP BY`, `COUNT`)")
        dados_prod, sql_prod = db.dql_produtividade_medica()
        st.dataframe(pd.DataFrame(dados_prod), use_container_width=True, hide_index=True)
        with st.expander("Ver Consulta SQL DQL 2", icon=":material/code:"):
            st.code(sql_prod, language="sql")


if __name__ == "__main__":
    main()
