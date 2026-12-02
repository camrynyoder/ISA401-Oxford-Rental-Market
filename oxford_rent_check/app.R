library(shiny)
library(bslib)
library(dplyr)
library(ggplot2)
library(readr)

# All comparisons are computed from the exported PDF-based sample.
# IMPORTANT: Review publication rights and price bases before deploying publicly.
rentals <- read_csv("data/listings_study_all.csv", show_col_types = FALSE) |>
  mutate(
    property_type = as.character(property_type),
    company = if_else(is.na(company) | company == "", "Not listed", company),
    has_name = !is.na(Name) & trimws(Name) != "",
    hud_ratio = all_in_per_month / hud_total_benchmark_fixed,
    gross_person_month = all_in_per_month / max_occupancy,
    # This figure is an estimate under the original dataset's occupancy assumptions.
    nine_month_cost_per_person = gross_person_month * 9
  ) |>
  filter(!is.na(hud_ratio), is.finite(hud_ratio), hud_total_benchmark_fixed > 0,
         !is.na(max_occupancy), max_occupancy > 0)

hud <- c(`0`=1010, `1`=1080, `2`=1380, `3`=1820, `4`=2050)
hud_fmr <- function(bedrooms) {
  if (is.na(bedrooms) || bedrooms < 0) return(NA_real_)
  if (bedrooms <= 4) return(unname(hud[as.character(bedrooms)]))
  2050 * (1 + 0.15 * (bedrooms - 4))
}
fmt_money <- function(x) ifelse(is.finite(x), paste0("$", format(round(x), big.mark=",", scientific=FALSE, trim=TRUE)), "N/A")
fmt_ratio <- function(x) ifelse(is.finite(x), sprintf("%.2fx",x), "N/A")
ON_CAMPUS <- 11076
MIAMI_ESTIMATE <- 6586

ui <- page_navbar(
  title = "Oxford Rent Check",
  theme = bs_theme(version = 5, bootswatch = "flatly", primary = "#164B57"),
  nav_panel("Market insights",
    div(class="container-fluid py-3",
      h2("What does renting in Oxford actually cost?"),
      p("Explore advertised rentals in Oxford, OH. These are sampled listings, not every Miami student's rent."),
      layout_columns(
        value_box(title="Listings analyzed", value=textOutput("sample_n",inline=TRUE), showcase=bsicons::bs_icon("houses")),
        value_box(title="Mean HUD ratio", value=textOutput("avg_hud",inline=TRUE), showcase=bsicons::bs_icon("graph-up-arrow")),
        value_box(title="Share above HUD", value=textOutput("pct_over",inline=TRUE), showcase=bsicons::bs_icon("percent")),
        col_widths=c(4,4,4)
      ),
      card(card_header("Filter the market"),
        layout_columns(
          selectInput("ins_type","Property type", choices=c("All","House","Apartment","Studio"), selected="All"),
          selectInput("ins_company","Management company", choices=c("All",sort(unique(rentals$company))), selected="All"),
          selectInput("ins_beds","Bedrooms", choices=c("All",sort(unique(rentals$bedrooms))),selected="All"),
          col_widths=c(4,4,4)
        ),
        p(class="small text-muted",textOutput("filter_note"))
      ),
      layout_columns(
        card(card_header("1. Houses vs. apartments: average HUD ratio"), plotOutput("type_plot",height=280), p(class="small", "Studios are shown separately. FMR reflects gross whole-unit rent.")),
        card(card_header("2. Do bedrooms matter?"), plotOutput("beds_plot",height=280), p(class="small", "Each dot is one listing; larger homes use extrapolated HUD FMR.")),
        col_widths=c(6,6)
      ),
      layout_columns(
        card(card_header("3. Rental companies: who charges more relative to HUD?"),plotOutput("company_plot",height=330),p(class="small", "Descriptive only. Companies differ in available properties, sizes, and sample counts.")),
        card(card_header("4. Do named houses cost more?"),plotOutput("name_plot",height=330),p(class="small", "A raw association, not evidence that a house name causes a premium.")),
        col_widths=c(6,6)
      ),
      card(card_header("5. Off-campus vs. Miami's published housing figures"),
        plotOutput("cost_plot",height=320),
        textOutput("cost_note"),
        p(class="small text-muted", "Miami on-campus housing $11,076/year; estimated off-campus housing $6,586/year. Rents are normalized to nine months for an illustrative comparison. This does not represent full lease obligations, food, furnishing differences, or all fees.")
      ),
      card(card_header("A few real house examples"), tableOutput("houses_table"),p(class="small text-muted", "Displayed for illustration; these are not a random sample of Oxford housing."))
    )
  ),
  nav_panel("Check my rent",
    div(class="container-fluid py-3",
      h2("How does your rent compare?"),
      p("Your inputs are used for calculations in this session only. They are not saved by this app."),
      layout_columns(
        card(
          card_header("Your rental details"),
          textInput("address","Address (optional)",placeholder="e.g., 123 High St"),
          numericInput("rent","Your rent, per person ($)",value=4500,min=0),
          selectInput("period","Your rent is paid",c("Per semester"="semester","Per month"="month")),
          numericInput("people","Rent-paying occupants",value=4,min=1,max=30),
          numericInput("bedrooms","Bedrooms in your property",value=4,min=0,max=30),
          selectInput("your_type","Property type",c("House","Apartment","Studio")),
          numericInput("semester_months","Months per semester (for conversion)",value=4.5,min=1,max=6,step=0.5),
          numericInput("utilities","Utilities per person, per month ($)",value=130,min=0),
          checkboxInput("utilities_included","My rent already includes utilities",FALSE),
          actionButton("calculate","Compare my rent",class="btn-primary w-100"),
          p(class="small text-muted mt-2", "The calculator assumes each occupant pays the entered amount. If your rent is for the entire unit, divide it among rent-paying occupants before entering it.")
        ),
        card(card_header("Your result"),
          uiOutput("personal_results"),
          hr(),
          h5("Compare with similar listed properties"),
          textOutput("peer_result"),
          hr(),
          h5("What does this mean?"),
          textOutput("personal_explanation")
        ),
        col_widths=c(5,7)
      )
    )
  ),
  nav_panel("About & methodology",
    div(class="container py-4",
      h2("How this study works"),
      p("Source: 'OxfordRentalData.csv' supplied for this Oxford rental market project. The analysis includes all 70 records from the supplied study dataset, including four houses without listing URLs. Missing URLs are tracked for documentation but are not grounds for exclusion."),
      h4("HUD Fair Market Rent comparison"),
      p("HUD ratio = estimated whole-unit rent plus utilities divided by the matching bedroom-count HUD benchmark. Ratios over 1.0 are above the benchmark, not proof of price gouging. The data uses Oxford ZIP 45056 FMR figures and extrapolates above four bedrooms at 15% of four-bedroom FMR per additional bedroom."),
      h4("On-campus comparison"),
      p("Uses the team's referenced Miami University 2026–27 housing figure of $11,076 and off-campus housing estimate of $6,586. Individual housing costs can differ substantially. We cannot determine whether a particular student pays more or less after moving out because this is not longitudinal data."),
      h4("Important limitations"),
      tags$ul(
        tags$li("Convenience sample of 70 collected rental listings, including four houses without source URLs; not a representative sample of all Miami students."),
        tags$li("Several third-party monthly listing prices could represent whole-unit rent rather than per-person rent; verify before publication."),
        tags$li("Utilities are estimated at $130 per occupant per month in the team's worksheet, unless you change the value in the personal calculator."),
        tags$li("Comparisons by management company, bedroom count, or house name are descriptive and may reflect other confounding property differences."),
        tags$li("Named houses may be disproportionately represented among large houses or certain management companies."),
        tags$li("Rental addresses and prices entered by visitors are not written to disk or a database."),
        tags$li("Before public deployment, confirm permission to publish or expose all included records, especially records without a source URL. Missing links do not invalidate observations, but do limit independent verification.")
      ),
      h4("What this app does not claim"),
      p("It does not determine whether rent is illegal, whether students are being scammed, or what all Miami students pay. It is an educational comparison tool."),
      tags$a("HUD FMR data documentation",href="https://www.huduser.gov/portal/dataset/fmr-api.html",target="_blank")
    )
  )
)

server <- function(input,output,session){
  filtered <- reactive({
    d <- rentals
    if(input$ins_type!="All") d <- filter(d,property_type==input$ins_type)
    if(input$ins_company!="All") d <- filter(d,company==input$ins_company)
    if(input$ins_beds!="All") d <- filter(d,bedrooms==as.numeric(input$ins_beds))
    d
  })
  output$sample_n <- renderText(nrow(filtered()))
  output$avg_hud <- renderText(if(nrow(filtered())) fmt_ratio(mean(filtered()$hud_ratio)) else "N/A")
  output$pct_over <- renderText(if(nrow(filtered())) sprintf("%.0f%%",mean(filtered()$hud_ratio>1)*100) else "N/A")
  output$filter_note <- renderText(paste("Showing",nrow(filtered()),"listings; the number in each subgroup matters for interpretation."))
  output$type_plot <- renderPlot({
    d <- filtered() |> group_by(property_type) |> summarize(ratio=mean(hud_ratio),n=n(),.groups="drop")
    validate(need(nrow(d)>0,"No listings match filters"))
    ggplot(d,aes(x=property_type,y=ratio))+geom_col(fill="#176C78",width=.55)+
      geom_hline(yintercept=1,linetype=2,color="#C07345")+
      geom_text(aes(label=paste0(sprintf("%.2fx",ratio)," (n=",n,")")),vjust=-.4,size=3.5)+
      coord_cartesian(ylim=c(0,max(d$ratio)*1.23))+labs(x=NULL,y="Mean HUD ratio")+theme_minimal(base_size=12)
  })
  output$beds_plot <- renderPlot({
    d <- filtered()
    validate(need(nrow(d)>0,"No listings match filters"))
    ggplot(d,aes(x=bedrooms,y=hud_ratio,color=property_type))+
      geom_hline(yintercept=1,linetype=2,color="#C07345")+
      geom_jitter(width=.14,height=0,alpha=.7,size=2.6)+
      scale_x_continuous(breaks=sort(unique(d$bedrooms)))+
      labs(x="Bedrooms",y="HUD ratio",color="Type")+theme_minimal(base_size=12)
  })
  output$company_plot <- renderPlot({
    d <- filtered() |> group_by(company) |> summarize(ratio=mean(hud_ratio),n=n(),.groups="drop") |> arrange(ratio)
    validate(need(nrow(d)>0,"No listings match filters"))
    ggplot(d,aes(x=reorder(company,ratio),y=ratio))+
      geom_col(fill="#176C78",width=.72)+
      geom_text(aes(label=paste0(sprintf("%.2fx",ratio)," · n=",n)),hjust=-.1,size=3)+
      coord_flip(ylim=c(0,max(d$ratio)*1.32))+labs(x=NULL,y="Mean HUD ratio")+theme_minimal(base_size=11)
  })
  output$name_plot <- renderPlot({
    d <- filtered() |> filter(property_type=="House") |>
      mutate(named=if_else(has_name,"Named house","Unnamed house")) |>
      group_by(named) |> summarize(ratio=mean(hud_ratio),n=n(),.groups="drop")
    validate(need(nrow(d)>0,"No houses match filters"))
    ggplot(d,aes(x=named,y=ratio)) + geom_col(fill="#176C78",width=.5)+
      geom_text(aes(label=paste0(sprintf("%.2fx",ratio)," (n=",n,")")),vjust=-.4,size=3.5)+
      coord_cartesian(ylim=c(0,max(d$ratio)*1.25))+labs(x=NULL,y="Mean HUD ratio")+theme_minimal(base_size=12)
  })
  output$cost_plot <- renderPlot({
    d <- filtered()
    validate(need(nrow(d)>0,"No listings match filters"))
    med <- median(d$nine_month_cost_per_person,na.rm=TRUE)
    v <- data.frame(category=c("Median sampled off-campus (9 months)","Miami on-campus housing (annual)","Miami off-campus estimate (annual)"),
                    amount=c(med,ON_CAMPUS,MIAMI_ESTIMATE))
    ggplot(v,aes(x=reorder(category,amount),y=amount))+
      geom_col(fill="#176C78",width=.58)+geom_text(aes(label=paste0("$",format(round(amount),big.mark=","))),hjust=-.1,size=3.5)+
      coord_flip(ylim=c(0,max(v$amount)*1.24))+labs(x=NULL,y="Housing cost ($)")+theme_minimal(base_size=12)
  })
  output$cost_note <- renderText("Caution: Nine months of modeled off-campus cost versus annual institutional figures is a scenario comparison, not an exact lease-to-dorm comparison.")
  output$houses_table <- renderTable({
    filtered() |> filter(property_type=="House") |> arrange(desc(hud_ratio)) |>
      transmute(Address=address,Company=company,`Bedrooms`=bedrooms,`HUD ratio`=sprintf("%.2fx",hud_ratio)) |> head(5)
  },striped=TRUE,spacing="s")

  result <- eventReactive(input$calculate,{
    req(is.finite(input$rent),input$rent>0,is.finite(input$people),input$people>=1,
        is.finite(input$bedrooms),input$bedrooms>=0,is.finite(input$semester_months),input$semester_months>0)
    pm <- if(input$period=="semester") input$rent/input$semester_months else input$rent
    utility <- if(isTRUE(input$utilities_included)) 0 else input$utilities
    gross <- (pm+utility)*input$people
    benchmark <- hud_fmr(input$bedrooms)
    list(pm=pm,person_gross=pm+utility,gross=gross,fmr=benchmark,ratio=gross/benchmark,
         monthly_gap=gross-benchmark,nine_month=(pm+utility)*9,
         bedrooms=input$bedrooms,people=input$people,typ=input$your_type)
  })
  output$personal_results <- renderUI({
    x <- result(); req(x)
    tagList(
      layout_columns(
        value_box(title="Your estimated HUD ratio", value=fmt_ratio(x$ratio)),
        value_box(title="Monthly cost per person", value=fmt_money(x$person_gross)),
        col_widths=c(6,6)
      ),
      tags$p(strong(paste0(fmt_money(abs(x$monthly_gap))," per month ",if(x$monthly_gap>=0) "above" else "below", " your HUD benchmark"))),
      tags$p(paste("Whole-unit monthly estimated gross rent:",fmt_money(x$gross),"| FMR:",fmt_money(x$fmr))),
      tags$p(paste("Illustrative nine-month personal housing cost:",fmt_money(x$nine_month))),
      tags$p(paste("Against Miami's on-campus figure:",fmt_money(abs(x$nine_month-ON_CAMPUS)),if(x$nine_month>ON_CAMPUS) "higher" else "lower","(illustrative only)."))
    )
  })
  output$peer_result <- renderText({
    x <- result();req(x)
    peers <- rentals |> filter(property_type==x$typ,bedrooms==x$bedrooms)
    if(nrow(peers)<5) {
      peers <- rentals |> filter(property_type==x$typ,abs(bedrooms-x$bedrooms)<=1)
      if(nrow(peers)<5) return("Not enough similar listings for a reliable peer comparison (minimum 5).")
      qualifier <- "same type, within one bedroom"
    } else qualifier <- "same type and bedroom count"
    med <- median(peers$gross_person_month,na.rm=TRUE)
    paste0("Compared with ",nrow(peers)," listings (",qualifier,"), your estimated monthly cost per person is ",fmt_money(abs(x$person_gross-med)),if(x$person_gross>=med) " higher" else " lower", " than the sample median of ",fmt_money(med),". This is a convenience sample, not a population estimate.")
  })
  output$personal_explanation <- renderText({
    x<-result();req(x)
    paste0("A HUD ratio of ",fmt_ratio(x$ratio)," means the estimated monthly cost of the entire property is ",
           if(x$ratio>=1) "above" else "below"," the housing benchmark for ",x$bedrooms,
           " bedrooms. It does not establish whether your rent is fair or legal. These figures use your entries, not an address-based lookup. ",
           "The app cannot tell whether your own costs increased after moving off campus without your previous on-campus bill.")
  })
}
shinyApp(ui,server)
