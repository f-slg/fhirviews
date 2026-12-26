# Alternative fixture experiment

Original evidence remains unchanged: [146-type matrix](QA-R4-OFFLINE-OBSERVED-51983010872.md)
and [16-type triage](QA-R4-TRIAGE-51983476500.md).
This experiment attempts four alternative row fixtures and one corrected
special operation payload only. All new values are synthetic. Exact model
requirements are drawn from HL7 R4 4.0.1 published specifications:

- [Parameters](https://hl7.org/fhir/R4/parameters.html) §2.45.3.1:
  a Parameters has no id, versionId or lastUpdated; parameter.name is
  required and a valueString may be used. The prior local example had an id.
  New minimal no-id payload is wrapped as the resource parameter using
  [Resource $validate](https://hl7.org/fhir/R4/resource-operation-validate.html).
  Generic read/write rather than a row constructor.
- [CapabilityStatement](https://hl7.org/fhir/R4/capabilitystatement.html):
  required status, date, kind, FHIR version, format; cpb-1 and cpb-2
  require a capability section and description/software/implementation.
  Requirements kind, REST server/read Patient, no external profile or
  operation canonical references. No claim of actual server capability.
- [TerminologyCapabilities](https://hl7.org/fhir/R4/terminologycapabilities.html):
  required status/date/kind and description/software/implementation
  constraint. Draft requirements with codeSystem.uri and expansion.paging.
  No claim of actual terminology service support.
- [Media](https://hl7.org/fhir/R4/media.html): required status and content
  Attachment with synthetic 1x1 PNG inline, contentType and dimensions.
- [ValueSet](https://hl7.org/fhir/R4/valueset.html): required status; compose
  include with system and two explicit concepts under vsd-1, vsd-2.
  Use only the publicly specified [AdministrativeGender code system](https://hl7.org/fhir/R4/codesystem-administrative-gender.html)
  (male and female codes as defined in R4); subset intentionally does
  not represent the full code system. No clinical eligibility semantics.

Four row fixtures are constructed via the installed candidate's public
fhir_mapping / fhir_from_table then serialized and checked against exact
expected domain fields; only then sent to the isolated HAPI $validate.
Parameters uses generic read/write and a standard operation envelope.
Positive and negative control calls are mandatory. In total at most seven
HTTP validation calls. No endpoints, persistence, credentials, real records,
licensed clinical vocabulary or external terminology. The same pinned
HAPI image and internal-only bridge are used. No raw diagnostics copied to
logs; issue code, safe path, severity and diagnostic-category hint only.

An accepted alternative is evidence only for that distinct synthetic
fixture, not a fix or validation of the earlier rejected example. No
stronger claim is made about full conformance, clinical validity or country IG.
