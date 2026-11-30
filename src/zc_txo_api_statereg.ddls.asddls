@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Inscrição estadual'
define view entity ZC_TXO_API_STATEREG
  as select from ztxo_ie
{
  key ie_uuid          as IeUuid,
      cnpj_uuid        as CnpjUuid,
      uf               as Uf,
      state_reg        as StateReg,
      is_exempt        as IsExempt,
      fiscal_profile   as FiscalProfile,
      is_default       as IsDefault,
      valid_from       as ValidFrom,
      valid_to         as ValidTo,
      status           as Status,
      last_changed_at  as LastChangedAt
}
where status = 'A' or status = 'I'
