# Synthetic teaching model. No real DHIS2 metadata or clinical records.
DEMO_NS <- "https://example.invalid/fhir/public-health-demo/"
PROVINCES <- c("Azuay","Bolívar","Cañar","Carchi","Chimborazo","Cotopaxi","El Oro","Esmeraldas","Galápagos","Guayas","Imbabura","Loja","Los Ríos","Manabí","Morona Santiago","Napo","Orellana","Pastaza","Pichincha","Santa Elena","Santo Domingo de los Tsáchilas","Sucumbíos","Tungurahua","Zamora Chinchipe")
DISEASES <- c("Sarampión","Rubéola","PFA")
STATES <- c("Pendiente","Confirmado","Descartado")
LABS <- c("Pendiente","Positivo","Negativo","No concluyente")

demo_cases <- function(n=240L, seed=42L) {
  stopifnot(n > 0, n <= 10000)
  set.seed(seed)
  onset <- as.Date("2026-01-01") + sample(0:315,n,TRUE)
  notification <- onset + sample(0:7,n,TRUE)
  investigation <- notification + sample(0:5,n,TRUE)
  investigation[sample(seq_len(n),floor(n*.12))] <- NA
  laboratory <- sample(LABS,n,TRUE,prob=c(.25,.15,.50,.10))
  classification <- ifelse(laboratory=="Positivo","Confirmado",
                    ifelse(laboratory=="Negativo","Descartado","Pendiente"))
  data.frame(case_id=sprintf("case-%05d",seq_len(n)),
    province=sample(PROVINCES,n,TRUE), disease=sample(DISEASES,n,TRUE),
    age=sample(0:80,n,TRUE), sex=sample(c("male","female","unknown"),n,TRUE),
    onset=onset, notification=notification, investigation=investigation,
    vaccine=sample(c("Documentada","Sin dosis","Desconocida"),n,TRUE,prob=c(.65,.15,.20)),
    laboratory=laboratory, classification=classification, stringsAsFactors=FALSE)
}

# This is a pedagogical, simplified Tracker-shaped payload, not a valid
# import to the DHIS2 API. Real UIDs and program stage mappings are absent.
tracker_payload <- function(x) {
  list(simulation=TRUE, trackedEntity=x$case_id,
    orgUnit=x$province, program="DEMO-VPD",
    attributes=list(list(attribute="DEMO-AGE",value=x$age)),
    enrollments=list(list(program="DEMO-VPD",enrolledAt=as.character(x$notification),
      events=list(list(programStage="DEMO-INVESTIGATION",
        dataValues=list(list(dataElement="DEMO-DISEASE",value=x$disease),
          list(dataElement="DEMO-LAB",value=x$laboratory),
          list(dataElement="DEMO-CLASSIFICATION",value=x$classification)))))))
}

cc <- function(code, system=paste0(DEMO_NS,"CodeSystem/local")) {
  list(coding=list(list(system=system,code=code)),text=code)
}
ref <- function(type,id) list(reference=paste0(type,"/",id))
ext <- function(name,value,type="valueString") {
  e <- list(url=paste0(DEMO_NS,name)); e[[type]] <- value; e
}
# Local demo codes only; do not claim SNOMED, LOINC or official VPD profiles.
to_fhir <- function(x) {
  out <- list()
  for(i in seq_len(nrow(x))) {
    z <- x[i,]; id <- z$case_id; pid <- paste0("p-",id)
    subject <- ref("Patient",pid)
    out[[length(out)+1L]] <- list(resourceType="Patient",id=pid,
      gender=z$sex, birthDate=format(z$onset-as.integer(z$age*365.25),"%Y-%m-%d"),
      extension=list(ext("age-at-onset",as.integer(z$age),"valueInteger")))
    e <- list(ext("province",z$province),ext("classification",z$classification),
      ext("vaccine-history",z$vaccine))
    if(!is.na(z$investigation)) e <- c(e,list(ext("investigation-date",as.character(z$investigation),"valueDate")))
    ver <- switch(z$classification,Confirmado="confirmed",Descartado="refuted","unconfirmed")
    out[[length(out)+1L]] <- list(resourceType="Condition",id=id,subject=subject,
      verificationStatus=cc(ver,"http://terminology.hl7.org/CodeSystem/condition-ver-status"),
      code=cc(z$disease),onsetDateTime=as.character(z$onset),
      recordedDate=as.character(z$notification),extension=e)
    if(z$laboratory!="Pendiente") {
      sid <- paste0("s-",id); oid <- paste0("o-",id)
      out[[length(out)+1L]] <- list(resourceType="Specimen",id=sid,subject=subject,
        type=cc("Muestra demo"))
      out[[length(out)+1L]] <- list(resourceType="Observation",id=oid,status="final",
        code=cc("Resultado VPD demo"),subject=subject,specimen=ref("Specimen",sid),
        valueCodeableConcept=cc(z$laboratory))
      out[[length(out)+1L]] <- list(resourceType="DiagnosticReport",id=paste0("dr-",id),
        status="final",code=cc("Informe VPD demo"),subject=subject,
        specimen=list(ref("Specimen",sid)),result=list(ref("Observation",oid)))
    }
    if(z$vaccine=="Documentada") {
      out[[length(out)+1L]] <- list(resourceType="Immunization",id=paste0("im-",id),
        status="completed",vaccineCode=cc("Vacuna demo"),patient=subject,
        occurrenceString="Fecha no disponible (simulación)")
    }
  }
  out
}
as_ndjson <- function(resources,path) {
  writeLines(vapply(resources,function(x) jsonlite::toJSON(x,auto_unbox=TRUE,null="null",digits=NA),character(1)),path,useBytes=TRUE)
  invisible(path)
}
demo_views <- function() {
  path <- function(n,t) paste0("extension.where(url='",DEMO_NS,n,"').value.ofType(",t,")")
  list(cases=fhirviews::vista_crear("Condition",c(patient="subject.reference",
    disease="code.text",onset="onset.ofType(dateTime)",notification="recordedDate",
    province=path("province","string"),classification=path("classification","string"),
    vaccine=path("vaccine-history","string"),investigation=path("investigation-date","date"))),
    patients=fhirviews::vista_crear("Patient",c(sex="gender",age=path("age-at-onset","integer"))),
    labs=fhirviews::vista_crear("Observation",c(patient="subject.reference",
      laboratory="value.ofType(CodeableConcept).text")))
}
analytical_tables <- function(resources) {
  p <- tempfile(fileext=".ndjson"); on.exit(unlink(p),add=TRUE)
  as_ndjson(resources,p)
  views <- demo_views()
  tables <- lapply(views,function(v) fhirviews::vista_ejecutar(p,v))
  a <- tables$cases; b <- tables$patients; l <- tables$labs
  b$patient <- paste0("Patient/",b$id); b$id <- NULL
  a <- merge(a,b,by="patient",all.x=TRUE,sort=FALSE)
  if(nrow(l)) { l$id <- NULL; a <- merge(a,l,by="patient",all.x=TRUE,sort=FALSE) }
  else a$laboratory <- rep(NA_character_,nrow(a))
  a$laboratory[is.na(a$laboratory)] <- "Pendiente"
  for(k in c("onset","notification","investigation")) a[[k]] <- as.Date(as.character(a[[k]]))
  a$age <- as.integer(a$age)
  stopifnot(!anyDuplicated(a$id),nrow(a)==nrow(tables$cases))
  a$delay <- as.numeric(a$investigation-a$notification)
  a$week <- format(a$notification,"%G-W%V") # ISO week only; not official MSP calendar
  a
}
metrics <- function(a) {
  n <- nrow(a); pct <- function(x) if(n) round(100*sum(x,na.rm=TRUE)/n,1) else NA_real_
  c(cases=n, confirmed=sum(a$classification=="Confirmado",na.rm=TRUE),
    timely=pct(!is.na(a$delay)&a$delay>=0&a$delay<=2),
    vaccine_known=pct(a$vaccine!="Desconocida"),
    lab_complete=pct(a$laboratory!="Pendiente"))
}
# Illustrative threshold, not an official epidemiological rule.
quality <- function(a) {
  data.frame(control=c("ID duplicado","Sin investigación","Investigación antes de notificación",
    "Notificación antes de inicio","Antecedente vacunal desconocido","Laboratorio pendiente",
    "Clasificación pendiente"),
    count=c(sum(duplicated(a$id)),sum(is.na(a$investigation)),sum(a$delay<0,na.rm=TRUE),
      sum(a$notification<a$onset,na.rm=TRUE),sum(a$vaccine=="Desconocida",na.rm=TRUE),
      sum(a$laboratory=="Pendiente",na.rm=TRUE),sum(a$classification=="Pendiente",na.rm=TRUE)))
}
