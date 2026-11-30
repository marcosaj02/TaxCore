@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Responsável / Signatário'
define view entity ZR_TXO_SIGNAT
  as select from ztxo_signat
  association to parent ZR_TXO_CNPJ as _Cnpj on $projection.CnpjUuid = _Cnpj.CnpjUuid
{
  key sig_uuid              as SigUuid,
      cnpj_uuid             as CnpjUuid,
      person_name           as PersonName,
      cpf                   as Cpf,

      // LGPD: CPF mascarado para a lista (campo calculado, só leitura)
      cast( concat( '***.',
              concat( substring( cpf, 4, 3 ),
                concat( '.',
                  concat( substring( cpf, 7, 3 ), '-**' ) ) ) ) as abap.char( 14 ) ) as CpfMasked,

      role_code             as RoleCode,
      email                 as Email,
      phone                 as Phone,
      is_primary            as IsPrimary,
      valid_from            as ValidFrom,
      valid_to              as ValidTo,
      status                as Status,

      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Cnpj
}
