INTERFACE zif_txo_load_entity
  PUBLIC.

  " Uma célula do arquivo: nome da coluna (minúsculo) e valor em texto.
  TYPES: BEGIN OF ty_cell,
           col TYPE string,
           val TYPE string,
         END OF ty_cell,
         ty_cells TYPE STANDARD TABLE OF ty_cell WITH EMPTY KEY.

  " Coluna do modelo de carga da entidade.
  TYPES: BEGIN OF ty_col,
           name     TYPE string,
           required TYPE abap_boolean,
         END OF ty_col,
         ty_cols TYPE STANDARD TABLE OF ty_col WITH EMPTY KEY.

  " Resultado da validação de uma linha.
  "  status        : VA válida, WN alerta, ER erro bloqueante
  "  nat_key       : chave natural normalizada (duplicidade dentro do arquivo)
  "  overlap_group : agrupa linhas que não podem ter vigência sobreposta
  "  cells         : valores normalizados (viram o JSON da linha)
  TYPES: BEGIN OF ty_result,
           status        TYPE c LENGTH 2,
           action        TYPE c LENGTH 8,
           text          TYPE c LENGTH 255,
           nat_key       TYPE string,
           overlap_group TYPE string,
           valid_from    TYPE d,
           valid_to      TYPE d,
           cells         TYPE ty_cells,
         END OF ty_result.

  " Linha validada a gravar (entrada) e resultado da gravação (saída) - etapa Efetivar.
  TYPES: BEGIN OF ty_commit_in,
           row_no       TYPE i,
           payload_json TYPE string,
         END OF ty_commit_in,
         ty_commit_ins TYPE STANDARD TABLE OF ty_commit_in WITH EMPTY KEY.

  TYPES: BEGIN OF ty_commit_out,
           row_no      TYPE i,
           ok          TYPE abap_boolean,
           target_uuid TYPE sysuuid_x16,
           text        TYPE c LENGTH 255,
         END OF ty_commit_out,
         ty_commit_outs TYPE STANDARD TABLE OF ty_commit_out WITH EMPTY KEY.

  METHODS get_entity_type
    RETURNING VALUE(rv_type) TYPE string.

  METHODS get_columns
    RETURNING VALUE(rt_cols) TYPE ty_cols.

  METHODS validate_row
    IMPORTING it_cells         TYPE ty_cells
    RETURNING VALUE(rs_result) TYPE ty_result.

  " Grava as linhas por EML no mesmo BO da tela (validações e determinações valem).
  " Não faz COMMIT: a transação é a da ação Efetivar do job.
  METHODS create_rows
    IMPORTING it_rows       TYPE ty_commit_ins
    RETURNING VALUE(rt_out) TYPE ty_commit_outs.

ENDINTERFACE.
