library(shiny)
library(bslib)
library(DT)
library(fhirviews)
source("R/model.R",local=TRUE,encoding="UTF-8")
theme <- bs_theme(version=5,bootswatch="flatly",primary="#14556d",base_font=font_system("system-ui"))
metric <- function(label,id) div(class="metric",span(class="metric-label",label),textOutput(id))
banner <- div(class="banner",strong("LABORATORIO · DATOS SINTÉTICOS"),
  " | No es una instancia oficial de MSP, OPS, DHIS2 ni Helios. No introducir datos personales.")
ui <- navbarPage("FHIR Public Health Lab",theme=theme,id="tab",
  header=tagList(tags$style(HTML("
    body{background:#f2f5f8;color:#163044}.banner{background:#e5edf3;padding:12px 20px;margin-bottom:18px;font-size:13px}
    .metric{background:#fff;border:1px solid #d9e3e9;border-radius:12px;padding:18px;margin-bottom:12px;min-height:100px}
    .metric-label{font-size:12px;text-transform:uppercase;letter-spacing:.04em;color:#476677}
    .metric .shiny-text-output{font-size:31px;font-weight:700;color:#14556d}.panelbox{background:white;border:1px solid #d9e3e9;border-radius:12px;padding:18px;margin-bottom:16px}
    pre{white-space:pre-wrap;word-break:break-word;max-height:480px;overflow:auto} .smallnote{font-size:12px;color:#476677}
    ")),banner),
  tabPanel("Sala situacional",sidebarLayout(
    sidebarPanel(width=3,
      selectInput("province","Provincia",c("Todas",PROVINCES)),
      selectInput("disease","Evento",c("Todos",DISEASES)),
      selectInput("state","Clasificación",c("Todas",STATES)),
      dateRangeInput("dates","Fecha de notificación",start="2026-01-01",end="2026-12-31"),
      actionButton("reset","Restablecer datos demo"),
      hr(),downloadButton("csv","Descargar CSV"),br(),br(),
      downloadButton("ndjson","Descargar FHIR NDJSON"),
      p(class="smallnote","La descarga respeta los filtros. La semana ISO es una aproximación didáctica.")),
    mainPanel(width=9,
      fluidRow(column(3,metric("Notificados","k_cases")),column(3,metric("Confirmados","k_confirmed")),
        column(3,metric("Investigación ≤ 2 días","k_timely")),column(3,metric("Vacunación conocida","k_vaccine"))),
      div(class="panelbox",h4("Tendencia semanal"),plotOutput("trend",height=280)),
      fluidRow(column(6,div(class="panelbox",h4("Distribución territorial"),plotOutput("territory",height=280))),
        column(6,div(class="panelbox",h4("Clasificación"),plotOutput("classification",height=280)))),
      div(class="panelbox",h4("Listado analítico FHIR"),DTOutput("table"))))),
  tabPanel("Registro e investigación",fluidRow(
    column(4,div(class="panelbox",h4("Notificación simulada"),
      selectInput("new_province","Provincia",PROVINCES,selected="Loja"),
      selectInput("new_disease","Evento",DISEASES),numericInput("new_age","Edad (años)",20,min=0,max=120),
      selectInput("new_sex","Sexo",c("male","female","unknown")),
      dateInput("new_onset","Inicio",value="2026-12-01"),
      dateInput("new_notification","Notificación",value="2026-12-02"),
      actionButton("register","Registrar caso ficticio",class="btn-primary"))),
    column(4,div(class="panelbox",h4("Investigación y clasificación"),
      selectInput("case","Caso",choices=NULL),
      checkboxInput("has_investigation","Investigación registrada",TRUE),
      dateInput("investigation","Fecha de investigación",value="2026-12-03"),
      selectInput("vaccine","Antecedente vacunal",c("Documentada","Sin dosis","Desconocida")),
      selectInput("lab","Laboratorio",LABS),selectInput("final_state","Clasificación manual",STATES),
      actionButton("save_case","Guardar cambios demo",class="btn-primary"),
      p(class="smallnote","La clasificación es una decisión manual simulada. Un resultado positivo no confirma automáticamente un evento."))),
    column(4,div(class="panelbox",h4("Registro seleccionado"),verbatimTextOutput("case_summary"),
      p(class="smallnote","Cambios aislados a esta sesión y en memoria; se pierden al cerrar."))))),
  tabPanel("Interoperabilidad",fluidRow(
    column(4,div(class="panelbox",h4("1 · Tracker simulado"),verbatimTextOutput("tracker_json"))),
    column(4,div(class="panelbox",h4("2 · FHIR R4 ilustrativo"),verbatimTextOutput("fhir_json"))),
    column(4,div(class="panelbox",h4("3 · SQL on FHIR"),verbatimTextOutput("view_json")))),
    div(class="panelbox",h4("Reconciliación de registros"),
      p("La transformación Tracker → FHIR es un mapeo local de demostración; la extracción usa fhirviews realmente. No se hacen llamadas HTTP."),
      tableOutput("reconciliation"))),
  tabPanel("Calidad e indicadores",fluidRow(
    column(6,div(class="panelbox",h4("Controles de calidad de la selección"),DTOutput("quality"))),
    column(6,div(class="panelbox",h4("Agregación real en DuckDB"),DTOutput("sql_table"),
      p(class="smallnote","Se crea una base temporal en memoria y se agrupa por evento y provincia.")))),
    div(class="panelbox",h4("Definición de indicadores"),
      tags$ul(tags$li("Notificados: una fila por caso FHIR Condition; no una fila por observación."),
        tags$li("Confirmados: clasificación epidemiológica local simulada."),
        tags$li("Investigación oportuna: casos investigados entre 0 y 2 días / todos los notificados."),
        tags$li("Antecedente conocido: Documentada o Sin dosis / todos los casos. No equivale a cobertura."),
        tags$li("Incidencia: no calculada sin denominador y catálogo territorial validados.")))),
  tabPanel("Arquitectura y estudio",div(class="panelbox",
    h3("Propuesta de referencia, no despliegue oficial"),
    p("DHIS2 Tracker / VPD-SMART → adaptador de metadatos → FHIR R4 → fhirviews / ViewDefinition → DuckDB → Shiny."),
    p("Helios orienta patrones de consulta, Bulk Data y colaboración. No se ejecuta un servidor Helios."),
    p("El flujo de laboratorio vincula Specimen, Observation y DiagnosticReport. Se utilizan identificadores locales ficticios."),
    tags$ul(tags$li("Validar metadatos y UIDs VPD-SMART v42 antes de usar la API."),
      tags$li("Definir perfiles, terminologías, reglas de caso, auditoría, autorización y acuerdos de intercambio."),
      tags$li("Integrar geoecu y pobecu tras armonizar códigos territoriales y denominadores."),
      tags$li("Comparar datos e indicadores contra la extracción nativa DHIS2 y probar interoperabilidad externa.")),
    tags$a(href="https://github.com/f-slg/fhirviews/tree/prototype/vpd-public-health/prototypes/vpd-public-health",target="_blank","Documentación del prototipo"))))
server <- function(input,output,session) {
  cases <- reactiveVal(demo_cases())
  resources <- reactive(to_fhir(cases()))
  analytical <- reactive(analytical_tables(resources()))
  observe({
    ids <- cases()$case_id
    selected <- isolate(input$case)
    if(is.null(selected)||!selected %in% ids) selected <- ids[1]
    updateSelectInput(session,"case",choices=ids,selected=selected)
  })
  selected_case <- reactive({
    req(input$case); z <- cases(); z <- z[z$case_id==input$case,,drop=FALSE]
    req(nrow(z)==1L); z
  })
  observeEvent(selected_case(),{
    z <- selected_case()
    updateCheckboxInput(session,"has_investigation",value=!is.na(z$investigation))
    updateDateInput(session,"investigation",value=if(is.na(z$investigation)) z$notification else z$investigation)
    updateSelectInput(session,"vaccine",selected=z$vaccine)
    updateSelectInput(session,"lab",selected=z$laboratory)
    updateSelectInput(session,"final_state",selected=z$classification)
  })
  observeEvent(input$reset,{cases(demo_cases());showNotification("Datos sintéticos restablecidos")})
  observeEvent(input$register,{
    req(input$new_onset,input$new_notification,input$new_age)
    if(input$new_onset>input$new_notification || input$new_age<0 || input$new_age>120 ||
       input$new_age!=floor(input$new_age)) {
      showNotification("Revise fechas y edad",type="error"); return()
    }
    x <- cases(); id <- sprintf("case-%05d",nrow(x)+1L)
    z <- data.frame(case_id=id,province=input$new_province,disease=input$new_disease,
      age=as.integer(input$new_age),sex=input$new_sex,onset=as.Date(input$new_onset),
      notification=as.Date(input$new_notification),investigation=as.Date(NA_character_),
      vaccine="Desconocida",laboratory="Pendiente",classification="Pendiente")
    cases(rbind(x,z)); updateSelectInput(session,"case",choices=c(x$case_id,id),selected=id)
    showNotification(paste("Registro creado:",id))
  })
  observeEvent(input$save_case,{
    z <- selected_case(); x <- cases(); i <- match(z$case_id,x$case_id)
    if(isTRUE(input$has_investigation) &&
      (is.null(input$investigation)||is.na(input$investigation)||input$investigation<z$notification)) {
      showNotification("La investigación no puede preceder la notificación",type="error");return()
    }
    x$investigation[i] <- if(isTRUE(input$has_investigation)) as.Date(input$investigation) else as.Date(NA_character_)
    x$vaccine[i] <- input$vaccine; x$laboratory[i] <- input$lab; x$classification[i] <- input$final_state
    cases(x);showNotification("Caso demo actualizado")
  })
  filtered <- reactive({
    req(input$dates); a <- analytical()
    if(input$province!="Todas") a <- a[a$province==input$province,,drop=FALSE]
    if(input$disease!="Todos") a <- a[a$disease==input$disease,,drop=FALSE]
    if(input$state!="Todas") a <- a[a$classification==input$state,,drop=FALSE]
    a[!is.na(a$notification)&a$notification>=input$dates[1]&a$notification<=input$dates[2],,drop=FALSE]
  })
  m <- reactive(metrics(filtered()))
  pct <- function(x) if(is.na(x)) "—" else paste0(x,"%")
  output$k_cases <- renderText(m()[["cases"]])
  output$k_confirmed <- renderText(m()[["confirmed"]])
  output$k_timely <- renderText(pct(m()[["timely"]]))
  output$k_vaccine <- renderText(pct(m()[["vaccine_known"]]))
  empty_plot <- function(a) {if(!nrow(a)){plot.new();text(.5,.5,"Sin casos en la selección");TRUE}else FALSE}
  output$trend <- renderPlot({
    a <- filtered(); if(empty_plot(a)) return()
    w <- sort(unique(a$week)); n <- table(factor(a$week,levels=w))
    conf <- table(factor(a$week[a$classification=="Confirmado"],levels=w))
    par(mar=c(7,4,1,1)); barplot(rbind(n-conf,conf),names.arg=w,las=2,
      col=c("#9ab9c6","#14556d"),border=NA,ylab="Casos",cex.names=.75)
    legend("topright",c("Otros","Confirmados"),fill=c("#9ab9c6","#14556d"),bty="n",cex=.8)
  })
  output$territory <- renderPlot({
    a <- filtered(); if(empty_plot(a)) return()
    par(mar=c(4,10,1,1)); barplot(rev(head(sort(table(a$province),decreasing=TRUE),10)),
      horiz=TRUE,las=1,col="#258191",border=NA,cex.names=.75,xlab="Casos")
  })
  output$classification <- renderPlot({
    a <- filtered(); if(empty_plot(a)) return()
    par(mar=c(5,4,1,1)); barplot(table(factor(a$classification,levels=STATES)),
      col=c("#c6a25a","#14556d","#93a9b4"),border=NA,ylab="Casos")
  })
  dt <- function(x) datatable(x,rownames=FALSE,options=list(pageLength=10,scrollX=TRUE))
  output$table <- renderDT(dt(filtered()))
  output$quality <- renderDT(dt(quality(filtered())))
  output$sql_table <- renderDT({
    con <- DBI::dbConnect(duckdb::duckdb(),dbdir=":memory:")
    on.exit(DBI::dbDisconnect(con,shutdown=TRUE),add=TRUE)
    DBI::dbWriteTable(con,"cases",filtered())
    dt(DBI::dbGetQuery(con,"SELECT province, disease, COUNT(*) AS cases, SUM(CASE WHEN classification='Confirmado' THEN 1 ELSE 0 END) AS confirmed FROM cases GROUP BY province,disease ORDER BY cases DESC,province,disease"))
  })
  output$case_summary <- renderPrint(selected_case())
  output$tracker_json <- renderText(jsonlite::toJSON(tracker_payload(selected_case()),auto_unbox=TRUE,pretty=TRUE))
  output$fhir_json <- renderText(jsonlite::toJSON(list(resourceType="Bundle",type="collection",
    entry=lapply(to_fhir(selected_case()),function(r) list(resource=r))),auto_unbox=TRUE,pretty=TRUE))
  output$view_json <- renderText(fhirviews::vista_json(demo_views()$cases))
  output$reconciliation <- renderTable({
    a <- analytical(); x <- cases()
    data.frame(source=c("Tracker demo","FHIR Condition","Vista analítica","Recursos FHIR totales"),
      count=c(nrow(x),sum(vapply(resources(),function(r) r$resourceType=="Condition",logical(1))),
        nrow(a),length(resources())))
  })
  output$csv <- downloadHandler(filename=function() "vpd-demo.csv",
    content=function(file) write.csv(filtered(),file,row.names=FALSE,fileEncoding="UTF-8"))
  output$ndjson <- downloadHandler(filename=function() "vpd-demo.ndjson",
    content=function(file) as_ndjson(to_fhir(cases()[cases()$case_id %in% filtered()$id,,drop=FALSE]),file))
}
shinyApp(ui,server)
