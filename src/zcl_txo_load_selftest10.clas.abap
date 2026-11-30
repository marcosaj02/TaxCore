CLASS zcl_txo_load_selftest10 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_load_selftest10 IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA lt_items TYPE zcl_txo_load_validator=>ty_items.
    DATA lv_total TYPE i.
    DATA lv_valid TYPE i.
    DATA lv_errs  TYPE i.
    DATA lv_error TYPE string.
    DATA lv_short TYPE string.
    DATA lv_vonly TYPE abap_boolean.

    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_csv) =
      `cnpj;person_name;cpf;role_code;email;phone;is_primary;valid_from;valid_to;action` && lv_nl &&
      `44838979000228;Maria Exemplo;529.982.247-25;REPL;maria@ex.com;;X;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;Joao Teste;11144477735;REPL;;;X;2026-11-01;2026-12-31;` && lv_nl &&
      `44838979000228;Joao Teste;11144477735;CONT;joao@ex.com;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;Joao Teste 2;11144477735;CONT;;;;2026-11-01;2026-12-31;` && lv_nl &&
      `44838979000228;Ana Sem Email;12345678909;RESP;;;X;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;Cpf Ruim;12345678900;REPL;;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;Funcao Ruim;11144477735;XXXX;;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;Email Ruim;11144477735;PROC;semarroba;;;2026-10-01;2026-12-31;` && lv_nl &&
      `44838979000228;;11144477735;PROC;;;;2026-10-01;2026-12-31;` && lv_nl &&
      `11222333000181;Sem Cnpj;11144477735;REPL;;;;2026-10-01;;` && lv_nl &&
      `44838979000228;Fora Vigencia;11144477735;PROC;;;;2027-01-01;;` && lv_nl &&
      `44838979000228;Principal Invalido;11144477735;PROC;;;Z;2026-10-01;2026-12-31;`.

    zcl_txo_load_validator=>run(
      EXPORTING iv_entity_type = 'SIGNAT'
                iv_file_type   = 'CSV'
                iv_content     = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv )
      IMPORTING et_items       = lt_items
                ev_total       = lv_total
                ev_valid       = lv_valid
                ev_errors      = lv_errs
                ev_error       = lv_error
                ev_error_short = lv_short
                ev_validate_only = lv_vonly ).

    IF lv_error IS NOT INITIAL.
      out->write( |REJEITADO: { lv_short }| ).
      RETURN.
    ENDIF.
    out->write( |SIGNAT: válidas { lv_valid } | && |com erro { lv_errs } | && |(esperado: 3 válidas, 9 com erro)| ).

    DATA(lv_leak) = 0.
    LOOP AT lt_items INTO DATA(ls_item).
      out->write( |  linha { ls_item-row_no } [{ ls_item-status }] { ls_item-error_text }| ).
      " LGPD: nenhuma mensagem pode conter o CPF
      IF ls_item-error_text CS `52998224725` OR ls_item-error_text CS `11144477735`
         OR ls_item-error_text CS `12345678909` OR ls_item-error_text CS `12345678900`.
        lv_leak = lv_leak + 1.
      ENDIF.
    ENDLOOP.
    out->write( |Mensagens que vazaram CPF: { lv_leak } (esperado 0)| ).
  ENDMETHOD.

ENDCLASS.

