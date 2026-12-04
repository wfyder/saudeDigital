"""
Camada de Acesso ao Banco de Dados (SGBD) — Projeto Integrador A3
Trilha Oracle Academy: Database Design & Programming with SQL
Contexto: Sistema de Prontuário Médico Eletrônico (Clínica SaúdeDigital)

Implementa os comandos SQL (DDL, DML e DQL) de forma explícita e comentada,
suportando conexão ao MySQL / MariaDB (Oracle VM VirtualBox) ou SQLite Espelho Local.
"""

from __future__ import annotations

import os
import sqlite3
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

try:
    import mysql.connector as mysql_connector
except ImportError:
    mysql_connector = None

try:
    import pymysql
except ImportError:
    pymysql = None


BASE_DIR = Path(__file__).resolve().parent.parent
SQL_DIR = BASE_DIR / "sql"
LOCAL_SQLITE_PATH = Path(__file__).resolve().parent / "saudedigital_prontuario_local.db"


@dataclass
class DBConfig:
    mode: str = "sqlite"  # "mysql" (VM VirtualBox) ou "sqlite" (Espelho Local)
    host: str = os.getenv("DB_HOST", "127.0.0.1")
    port: int = int(os.getenv("DB_PORT", "3306"))
    user: str = os.getenv("DB_USER", "root")
    password: str = os.getenv("DB_PASSWORD", "root")
    database: str = os.getenv("DB_NAME", "saudedigital_prontuario")


class DatabaseManager:
    """Gerencia conexões e executa instruções SQL explícitas (CRUD e DQL)."""

    def __init__(self, config: DBConfig):
        self.config = config
        if self.config.mode == "sqlite":
            self._ensure_sqlite_initialized()

    # =========================================================================
    # 1. CONEXÃO COM O SGBD (MYSQL/MARIADB NA VM OU SQLITE LOCAL)
    # =========================================================================

    def _get_mysql_connection(self, include_db: bool = True):
        db_name = self.config.database if include_db else None
        if mysql_connector is not None:
            return mysql_connector.connect(
                host=self.config.host,
                port=self.config.port,
                user=self.config.user,
                password=self.config.password,
                database=db_name,
                charset="utf8mb4",
                autocommit=False,
                connection_timeout=5,
            )
        if pymysql is not None:
            return pymysql.connect(
                host=self.config.host,
                port=self.config.port,
                user=self.config.user,
                password=self.config.password,
                database=db_name,
                charset="utf8mb4",
                autocommit=False,
                connect_timeout=5,
            )
        raise RuntimeError("Instale mysql-connector-python ou PyMySQL.")

    def _get_sqlite_connection(self) -> sqlite3.Connection:
        conn = sqlite3.connect(str(LOCAL_SQLITE_PATH))
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys = ON;")
        return conn

    def test_connection(self) -> Tuple[bool, str]:
        try:
            if self.config.mode == "mysql":
                conn = self._get_mysql_connection(include_db=True)
                cur = conn.cursor()
                cur.execute("SELECT VERSION(), DATABASE();")
                ver, db_name = cur.fetchone()
                cur.close()
                conn.close()
                return True, f"MySQL/MariaDB ({ver}) ativo em {self.config.host}:{self.config.port} [{db_name}]"
            else:
                conn = self._get_sqlite_connection()
                conn.execute("SELECT 1;")
                conn.close()
                return True, f"Banco Local SQLite ativo ({LOCAL_SQLITE_PATH.name} — 7 tabelas 3FN)"
        except Exception as exc:
            return False, f"Falha na conexão: {exc}"

    def _adapt_sql_for_sqlite(self, sql: str) -> str:
        adapted = sql.replace("%s", "?")
        adapted = adapted.replace(
            "DATE_FORMAT(pr.data_registro, '%d/%m/%Y %H:%i')",
            "strftime('%d/%m/%Y %H:%M', pr.data_registro)",
        )
        adapted = adapted.replace(
            "DATE_FORMAT(c.data_hora, '%d/%m/%Y %H:%i')",
            "strftime('%d/%m/%Y %H:%M', c.data_hora)",
        )
        adapted = adapted.replace(
            "CONCAT(m.crm, '/', m.uf_crm)",
            "(m.crm || '/' || m.uf_crm)",
        )
        return adapted

    def fetch_all(self, sql: str, params: Tuple[Any, ...] = ()) -> List[Dict[str, Any]]:
        if self.config.mode == "mysql":
            conn = self._get_mysql_connection(include_db=True)
            try:
                cur = conn.cursor()
                cur.execute(sql, params)
                cols = [c[0] for c in cur.description] if cur.description else []
                rows = [dict(zip(cols, r)) for r in cur.fetchall()]
                cur.close()
                return rows
            finally:
                conn.close()
        else:
            conn = self._get_sqlite_connection()
            try:
                cur = conn.cursor()
                cur.execute(self._adapt_sql_for_sqlite(sql), params)
                rows = [dict(r) for r in cur.fetchall()]
                cur.close()
                return rows
            finally:
                conn.close()

    def execute_dml(self, sql: str, params: Tuple[Any, ...] = ()) -> int:
        if self.config.mode == "mysql":
            conn = self._get_mysql_connection(include_db=True)
            try:
                cur = conn.cursor()
                cur.execute(sql, params)
                last_id = cur.lastrowid or cur.rowcount
                conn.commit()
                cur.close()
                return last_id
            except Exception:
                conn.rollback()
                raise
            finally:
                conn.close()
        else:
            conn = self._get_sqlite_connection()
            try:
                cur = conn.cursor()
                cur.execute(self._adapt_sql_for_sqlite(sql), params)
                last_id = cur.lastrowid or cur.rowcount
                conn.commit()
                cur.close()
                return last_id
            except Exception:
                conn.rollback()
                raise
            finally:
                conn.close()

    # =========================================================================
    # 2. INICIALIZAÇÃO DO ESQUEMA 3FN E MASSA DE TESTES
    # =========================================================================

    def _ensure_sqlite_initialized(self, force_reset: bool = False) -> None:
        if LOCAL_SQLITE_PATH.exists() and not force_reset:
            try:
                conn = self._get_sqlite_connection()
                cur = conn.execute("SELECT id_prontuario, anamnese FROM prontuario LIMIT 1;")
                cur.fetchone()
                conn.close()
                return
            except Exception:
                conn.close()

        if LOCAL_SQLITE_PATH.exists():
            LOCAL_SQLITE_PATH.unlink()

        conn = self._get_sqlite_connection()
        cur = conn.cursor()
        cur.executescript(
            """
            CREATE TABLE especialidade (
                id_especialidade INTEGER PRIMARY KEY AUTOINCREMENT,
                nome_especialidade TEXT NOT NULL UNIQUE,
                sigla TEXT NOT NULL UNIQUE,
                ativa INTEGER NOT NULL DEFAULT 1
            );

            CREATE TABLE paciente (
                id_paciente INTEGER PRIMARY KEY AUTOINCREMENT,
                cpf TEXT NOT NULL UNIQUE,
                cartao_sus TEXT NULL UNIQUE,
                nome_completo TEXT NOT NULL,
                data_nascimento TEXT NOT NULL,
                sexo TEXT NOT NULL,
                tipo_sanguineo TEXT NULL,
                alergias TEXT NULL DEFAULT 'Nenhuma alergia relatada',
                logradouro TEXT NOT NULL,
                numero TEXT NOT NULL,
                bairro TEXT NOT NULL,
                cidade TEXT NOT NULL,
                uf TEXT NOT NULL DEFAULT 'SP',
                cep TEXT NOT NULL,
                data_cadastro TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
                ativo INTEGER NOT NULL DEFAULT 1
            );

            CREATE TABLE telefone_paciente (
                id_telefone INTEGER PRIMARY KEY AUTOINCREMENT,
                id_paciente INTEGER NOT NULL,
                numero_telefone TEXT NOT NULL,
                tipo_telefone TEXT NOT NULL DEFAULT 'CELULAR',
                UNIQUE (id_paciente, numero_telefone),
                FOREIGN KEY (id_paciente) REFERENCES paciente (id_paciente) ON DELETE CASCADE
            );

            CREATE TABLE medico (
                id_medico INTEGER PRIMARY KEY AUTOINCREMENT,
                crm TEXT NOT NULL,
                uf_crm TEXT NOT NULL DEFAULT 'SP',
                nome_completo TEXT NOT NULL,
                email TEXT NOT NULL UNIQUE,
                id_especialidade INTEGER NOT NULL,
                ativo INTEGER NOT NULL DEFAULT 1,
                UNIQUE (crm, uf_crm),
                FOREIGN KEY (id_especialidade) REFERENCES especialidade (id_especialidade) ON DELETE RESTRICT
            );

            CREATE TABLE consulta (
                id_consulta INTEGER PRIMARY KEY AUTOINCREMENT,
                id_paciente INTEGER NOT NULL,
                id_medico INTEGER NOT NULL,
                data_hora TEXT NOT NULL,
                tipo_atendimento TEXT NOT NULL DEFAULT 'AMBULATORIAL',
                motivo_consulta TEXT NOT NULL,
                status_consulta TEXT NOT NULL DEFAULT 'AGENDADA',
                ativo INTEGER NOT NULL DEFAULT 1,
                FOREIGN KEY (id_paciente) REFERENCES paciente (id_paciente) ON DELETE RESTRICT,
                FOREIGN KEY (id_medico) REFERENCES medico (id_medico) ON DELETE RESTRICT
            );

            CREATE TABLE prontuario (
                id_prontuario INTEGER PRIMARY KEY AUTOINCREMENT,
                id_consulta INTEGER NOT NULL UNIQUE,
                pressao_arterial TEXT NULL,
                temperatura_c REAL NULL,
                frequencia_cardiaca INTEGER NULL,
                anamnese TEXT NOT NULL,
                hipotese_diagnostica TEXT NOT NULL,
                cid10 TEXT NOT NULL,
                conduta_medica TEXT NOT NULL,
                data_registro TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
                FOREIGN KEY (id_consulta) REFERENCES consulta (id_consulta) ON DELETE CASCADE
            );

            CREATE TABLE prescricao_item (
                id_prescricao INTEGER PRIMARY KEY AUTOINCREMENT,
                id_prontuario INTEGER NOT NULL,
                medicamento TEXT NOT NULL,
                dosagem TEXT NOT NULL,
                posologia TEXT NOT NULL,
                FOREIGN KEY (id_prontuario) REFERENCES prontuario (id_prontuario) ON DELETE CASCADE
            );
            """
        )

        dml_file = SQL_DIR / "02_dml_dados_e_operacoes.sql"
        if dml_file.exists():
            lines = [
                ln
                for ln in dml_file.read_text(encoding="utf-8").splitlines()
                if not ln.strip().upper().startswith("USE ")
            ]
            cur.executescript("\n".join(lines))

        conn.commit()
        conn.close()

    def reset_database(self) -> Tuple[bool, str]:
        try:
            if self.config.mode == "sqlite":
                self._ensure_sqlite_initialized(force_reset=True)
                return True, "Banco SQLite local reiniciado com sucesso."

            ddl = (SQL_DIR / "01_ddl_esquema.sql").read_text(encoding="utf-8")
            dml = (SQL_DIR / "02_dml_dados_e_operacoes.sql").read_text(encoding="utf-8")
            conn = self._get_mysql_connection(include_db=False)
            cur = conn.cursor()
            for script in (ddl, dml):
                for stmt in [s.strip() for s in script.split(";") if s.strip()]:
                    cur.execute(stmt)
            conn.commit()
            cur.close()
            conn.close()
            return True, "Banco MySQL/MariaDB recriado com sucesso na VM."
        except Exception as exc:
            return False, f"Erro ao recriar banco: {exc}"

    # =========================================================================
    # 3. CONSULTA (READ — ITEM 2.4 DO EDITAL)
    # =========================================================================

    def listar_especialidades(self) -> List[Dict[str, Any]]:
        sql = "SELECT id_especialidade, nome_especialidade, sigla FROM especialidade WHERE ativa = 1 ORDER BY nome_especialidade;"
        return self.fetch_all(sql)

    def listar_pacientes(self) -> List[Dict[str, Any]]:
        sql = """
        SELECT id_paciente, nome_completo, cpf, data_nascimento, sexo, tipo_sanguineo, alergias, cidade, uf
        FROM paciente
        WHERE ativo = 1
        ORDER BY nome_completo;
        """
        return self.fetch_all(sql)

    def listar_medicos(self, id_especialidade: Optional[int] = None) -> Tuple[List[Dict[str, Any]], str]:
        sql = """
        SELECT
            m.id_medico,
            m.nome_completo AS medico,
            CONCAT(m.crm, '/', m.uf_crm) AS crm,
            e.sigla,
            e.nome_especialidade AS especialidade,
            m.email
        FROM medico m
        INNER JOIN especialidade e ON m.id_especialidade = e.id_especialidade
        WHERE m.ativo = 1
          AND (%s IS NULL OR m.id_especialidade = %s)
        ORDER BY m.nome_completo;
        """
        return self.fetch_all(sql, (id_especialidade, id_especialidade)), sql.strip()

    def listar_consultas(self, status_filtro: str = "TODAS") -> Tuple[List[Dict[str, Any]], str]:
        sql = """
        SELECT
            c.id_consulta,
            DATE_FORMAT(c.data_hora, '%d/%m/%Y %H:%i') AS data_hora_fmt,
            p.nome_completo AS paciente,
            m.nome_completo AS medico,
            e.nome_especialidade AS especialidade,
            c.tipo_atendimento,
            c.motivo_consulta,
            c.status_consulta,
            c.ativo
        FROM consulta c
        INNER JOIN paciente p      ON c.id_paciente      = p.id_paciente
        INNER JOIN medico m        ON c.id_medico        = m.id_medico
        INNER JOIN especialidade e ON m.id_especialidade = e.id_especialidade
        WHERE (%s = 'TODAS' OR c.status_consulta = %s)
        ORDER BY c.data_hora DESC;
        """
        return self.fetch_all(sql, (status_filtro, status_filtro)), sql.strip()

    def listar_prontuarios(self, busca: str = "") -> Tuple[List[Dict[str, Any]], str]:
        sql = """
        SELECT
            pr.id_prontuario,
            DATE_FORMAT(pr.data_registro, '%d/%m/%Y %H:%i') AS data_registro_fmt,
            p.nome_completo AS paciente,
            p.cpf,
            p.tipo_sanguineo,
            p.alergias,
            m.nome_completo AS medico,
            CONCAT(m.crm, '/', m.uf_crm) AS crm,
            e.nome_especialidade AS especialidade,
            c.tipo_atendimento,
            c.motivo_consulta,
            pr.pressao_arterial,
            pr.temperatura_c,
            pr.frequencia_cardiaca,
            pr.anamnese,
            pr.hipotese_diagnostica,
            pr.cid10,
            pr.conduta_medica
        FROM prontuario pr
        INNER JOIN consulta c      ON pr.id_consulta     = c.id_consulta
        INNER JOIN paciente p      ON c.id_paciente      = p.id_paciente
        INNER JOIN medico m        ON c.id_medico        = m.id_medico
        INNER JOIN especialidade e ON m.id_especialidade = e.id_especialidade
        WHERE (%s = '' OR p.nome_completo LIKE %s OR pr.cid10 LIKE %s OR pr.hipotese_diagnostica LIKE %s)
        ORDER BY pr.data_registro DESC;
        """
        termo = busca.strip()
        like = f"%{termo}%"
        return self.fetch_all(sql, (termo, like, like, like)), sql.strip()

    def listar_prescricoes(self, id_prontuario: int) -> List[Dict[str, Any]]:
        sql = """
        SELECT id_prescricao, medicamento, dosagem, posologia
        FROM prescricao_item
        WHERE id_prontuario = %s
        ORDER BY id_prescricao;
        """
        return self.fetch_all(sql, (id_prontuario,))

    # =========================================================================
    # 4. INSERÇÃO (CREATE — ITEM 2.4 DO EDITAL)
    # =========================================================================

    def cadastrar_paciente(
        self,
        cpf: str,
        nome_completo: str,
        data_nascimento: str,
        sexo: str,
        tipo_sanguineo: str,
        alergias: str,
        logradouro: str,
        numero: str,
        bairro: str,
        cidade: str,
        uf: str,
        cep: str,
        telefone: str,
        tipo_telefone: str,
    ) -> Tuple[int, str]:
        sql_pac = """
        INSERT INTO paciente (
            cpf, nome_completo, data_nascimento, sexo, tipo_sanguineo, alergias,
            logradouro, numero, bairro, cidade, uf, cep, ativo
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, 1);
        """
        novo_id = self.execute_dml(
            sql_pac,
            (
                cpf,
                nome_completo,
                data_nascimento,
                sexo,
                tipo_sanguineo,
                alergias or "Nenhuma alergia relatada",
                logradouro,
                numero,
                bairro,
                cidade,
                uf.upper(),
                cep,
            ),
        )

        sql_tel = """
        INSERT INTO telefone_paciente (id_paciente, numero_telefone, tipo_telefone)
        VALUES (%s, %s, %s);
        """
        if telefone.strip():
            self.execute_dml(sql_tel, (novo_id, telefone.strip(), tipo_telefone))

        return novo_id, f"{sql_pac.strip()}\n\n{sql_tel.strip()}"

    def agendar_consulta(
        self,
        id_paciente: int,
        id_medico: int,
        data_hora: str,
        tipo_atendimento: str,
        motivo_consulta: str,
    ) -> Tuple[int, str]:
        sql = """
        INSERT INTO consulta (id_paciente, id_medico, data_hora, tipo_atendimento, motivo_consulta, status_consulta, ativo)
        VALUES (%s, %s, %s, %s, %s, 'AGENDADA', 1);
        """
        novo_id = self.execute_dml(sql, (id_paciente, id_medico, data_hora, tipo_atendimento, motivo_consulta))
        return novo_id, sql.strip()

    def registrar_prontuario(
        self,
        id_consulta: int,
        pressao_arterial: str,
        temperatura_c: float,
        frequencia_cardiaca: int,
        anamnese: str,
        hipotese_diagnostica: str,
        cid10: str,
        conduta_medica: str,
        medicamento: str,
        dosagem: str,
        posologia: str,
    ) -> Tuple[int, str]:
        sql_pront = """
        INSERT INTO prontuario (
            id_consulta, pressao_arterial, temperatura_c, frequencia_cardiaca,
            anamnese, hipotese_diagnostica, cid10, conduta_medica
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s);
        """
        id_pront = self.execute_dml(
            sql_pront,
            (
                id_consulta,
                pressao_arterial,
                temperatura_c,
                frequencia_cardiaca,
                anamnese,
                hipotese_diagnostica,
                cid10.upper().strip(),
                conduta_medica,
            ),
        )

        sql_presc = """
        INSERT INTO prescricao_item (id_prontuario, medicamento, dosagem, posologia)
        VALUES (%s, %s, %s, %s);
        """
        if medicamento.strip():
            self.execute_dml(sql_presc, (id_pront, medicamento.strip(), dosagem.strip(), posologia.strip()))

        sql_upd = "UPDATE consulta SET status_consulta = 'CONCLUIDA' WHERE id_consulta = %s;"
        self.execute_dml(sql_upd, (id_consulta,))

        return id_pront, f"{sql_pront.strip()}\n\n{sql_presc.strip()}\n\n{sql_upd}"

    # =========================================================================
    # 5. EXCLUSÃO / INATIVAÇÃO (DELETE — ITEM 2.4 DO EDITAL)
    # =========================================================================

    def inativar_consulta(self, id_consulta: int) -> str:
        sql = """
        UPDATE consulta
        SET status_consulta = 'CANCELADA',
            ativo = 0
        WHERE id_consulta = %s;
        """
        self.execute_dml(sql, (id_consulta,))
        return sql.strip()

    def excluir_consulta_fisicamente(self, id_consulta: int) -> str:
        sql = "DELETE FROM consulta WHERE id_consulta = %s;"
        self.execute_dml(sql, (id_consulta,))
        return sql

    # =========================================================================
    # 6. CONSULTAS ANALÍTICAS DQL (ITEM 2.2 DO EDITAL)
    # =========================================================================

    def dql_atendimentos_por_especialidade(self, dt_inicio: str, dt_fim: str) -> Tuple[List[Dict[str, Any]], str]:
        sql = """
        SELECT
            e.sigla AS sigla,
            e.nome_especialidade AS especialidade,
            COUNT(c.id_consulta) AS total_consultas,
            COUNT(pr.id_prontuario) AS total_prontuarios,
            ROUND(AVG(pr.temperatura_c), 1) AS media_temp_c,
            ROUND(AVG(pr.frequencia_cardiaca), 0) AS media_fc_bpm
        FROM especialidade e
        LEFT JOIN medico m      ON m.id_especialidade = e.id_especialidade
        LEFT JOIN consulta c    ON c.id_medico = m.id_medico
                               AND c.ativo = 1
                               AND c.data_hora BETWEEN %s AND %s
        LEFT JOIN prontuario pr ON pr.id_consulta = c.id_consulta
        GROUP BY e.id_especialidade, e.sigla, e.nome_especialidade
        ORDER BY total_consultas DESC;
        """
        params = (f"{dt_inicio} 00:00:00", f"{dt_fim} 23:59:59")
        return self.fetch_all(sql, params), sql.strip()

    def dql_produtividade_medica(self) -> Tuple[List[Dict[str, Any]], str]:
        sql = """
        SELECT
            m.nome_completo AS medico,
            CONCAT(m.crm, '/', m.uf_crm) AS crm,
            e.nome_especialidade AS especialidade,
            COUNT(DISTINCT c.id_consulta) AS consultas,
            COUNT(DISTINCT pr.id_prontuario) AS prontuarios,
            COUNT(pi.id_prescricao) AS prescricoes
        FROM medico m
        INNER JOIN especialidade e   ON m.id_especialidade = e.id_especialidade
        LEFT JOIN consulta c         ON c.id_medico        = m.id_medico AND c.ativo = 1
        LEFT JOIN prontuario pr      ON pr.id_consulta     = c.id_consulta
        LEFT JOIN prescricao_item pi ON pi.id_prontuario   = pr.id_prontuario
        GROUP BY m.id_medico, m.nome_completo, m.crm, m.uf_crm, e.nome_especialidade
        ORDER BY prontuarios DESC;
        """
        return self.fetch_all(sql), sql.strip()
