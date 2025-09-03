library(shiny)
library(leaflet)
library(data.table)
library(plotly)
library(shinydashboard)
library(dplyr)
library(readxl)
library(sf)
library(shinyjs)

# Load the dataset
data <- read.csv("data.csv")

# Filter data to keep only rows with non-null latitude and longitude
data <- data %>% filter(!is.na(Rpt_Latitude) & !is.na(Rpt_Longitude))

# Ensure unique identifier for each point
data$UniqueID <- seq_len(nrow(data))

# Sort Cluster values and format as Cluster 1, Cluster 2, etc., in the correct order
data$Cluster <- factor(data$Cluster, levels = sort(unique(data$Cluster)))
data$Cluster <- paste("Cluster", data$Cluster)
cluster_choices <- c("All", paste("Cluster", sort(unique(as.numeric(gsub("Cluster ", "", data$Cluster))))))

# Column Mapping
column_mapping <- list(
  PSL = 'Posted Speed Limit',
  Wth = 'Weather',
  Lgt = 'Lighting Condition',
  Ent = 'Entering Roads',
  RdT = 'Road Type',
  RdA = 'Road Alignment',
  Srf = 'Surface Condition',
  TCD = 'Traffic Control Device',
  HAE = 'Harmful Event',
  Int = 'Intersection Related',
  FHE = 'First Harmful Event',
  Obj = 'Object Struck',
  RdC = 'Road Class',
  RdR = 'Road Location',
  PhF = 'Physical Features',
  PpG = 'Population Group',
  Age = 'Age'
)

# Exclude specific columns for the secondary dropdown
excluded_columns <- c("SL", "ID", "Rpt_Latitude", "Rpt_Longitude", "Sev", "Cluster")
secondary_columns <- setdiff(names(data), excluded_columns)

# Apply column mapping for the dropdown
secondary_choices <- setNames(secondary_columns, sapply(secondary_columns, function(col) {
  if (col %in% names(column_mapping)) {
    return(column_mapping[[col]])
  } else {
    return(col)
  }
}))

# Load Texas state boundary
texas_boundary <- st_read("https://raw.githubusercontent.com/PublicaMundi/MappingAPI/master/data/geojson/us-states.json") %>%
  filter(name == "Texas")

# Define UI
ui <- fluidPage(
  tags$head(
    tags$style(
      HTML(
        "
        html, body {
        height: 100%;
        width: 100%;
        margin: 0;
        padding: 0;
        overflow: hidden;
      }
      #map {
        position: absolute;
        top: 0;
        bottom: 0;
        right: 0;
        left: 0;
        z-index: 1;
      }
        .sidebar {
          position: absolute;
          top: 0;
          left: -250px;
          width: 250px;
          height: 100%;
          background-color: #fff;
          padding: 15px;
          transition: left 0.3s;
          z-index: 1000;
          overflow: hidden;
        }
        .sidebar.open {
          left: 0;
        }
        .toggle-btn, .close-btn {
          position: absolute;
          top: 10px;
          z-index: 1100;
          background-color: #007bff;
          color: #ffffff;
          padding: 5px 10px;
          cursor: pointer;
          border-radius: 5px;
        }
        .toggle-btn {
          left: 10px;
        }
        .close-btn {
          right: 10px;
          display: none;
        }
        .sidebar.open ~ .toggle-btn {
          display: none;
        }
        .sidebar.open .close-btn {
          display: block;
        }
      "
      )
    )
  ),

  # Include shinyjs
  useShinyjs(),
  tags$head(
    # Include external CSS and JS
    tags$link(rel = "stylesheet", type = "text/css", href = "styles.css"),
    tags$script(src = "main.js"),
    # Include jQuery UI for draggable functionality
    tags$script(src = "https://code.jquery.com/ui/1.12.1/jquery-ui.min.js"),
    tags$link(
      rel = "stylesheet",
      href = "https://code.jquery.com/ui/1.12.1/themes/base/jquery-ui.css"
    ),
    # Include google maps
    tags$script(
      src = "https://maps.googleapis.com/maps/api/js?key=${Sys.getenv('MAP_KEY')}"
    ),
  ),
  
  # Draggable Absolute Panel for Google Street View
  absolutePanel(
    id = "streetViewPanel", class = "panel panel-default",
    top = 10, left = "auto", right = 20, width = 600, height = 400,
    draggable = TRUE,
    style = "background: white; padding: 10px; z-index: 1000; display: none;",
    
    tags$div(
      style = "position: relative;",
      tags$div(id = "streetView", style = "width:100%;height: 380px;"),
      tags$button(
        id = "closeStreetView", 
        "Close", 
        style = ""
      )
    )
  ),

  div(
    id = "sidebar",
    class = "sidebar",
    actionButton("close_sidebar", "X", class = "close-btn"),
    br(),
    br(),
    selectInput(
      "cluster",
      "Select Cluster:",
      choices = cluster_choices,
      selected = "All",
      multiple = FALSE,
      width = "100%"
    ),
    selectInput(
      "secondary",
      "Select Attribute:",
      choices = secondary_choices,
      selected = names(secondary_choices)[1],
      multiple = FALSE,
      width = "100%"
    ),
    actionButton("reset", "Reset"),
    br(),
    br(),
    tableOutput("valueTable"),
    plotlyOutput("barChart")
  ),

  div(class = "toggle-btn", id = "toggle_sidebar", "☰"),

  tags$div(
    id = "infoBox",
    class = "info-card",
    tags$div(class = "close-btn", "X"),
    htmlOutput("pointDetails")
  ),

  # Leaflet Map
  leafletOutput("map", width = "100vw", height = "100vh"),

  # Toggle Sidebar JS
  tags$script(HTML(
    "
    function toggleSidebar() {
      var sidebar = document.getElementById('sidebar');
      sidebar.classList.toggle('open');
    }
    document.getElementById('toggle_sidebar').onclick = toggleSidebar;
    document.getElementById('close_sidebar').onclick = toggleSidebar;
  "
  ))
)

# Define server logic
server <- function(input, output, session) {
  # Reactive data based on selected cluster
  filteredData <- reactive({
    if (input$cluster == "All") {
      data
    } else {
      data %>% filter(Cluster == input$cluster)
    }
  })
  
  # Calculate center of the map
  center_lat <- mean(data$Rpt_Latitude, na.rm = TRUE)
  center_lng <- mean(data$Rpt_Longitude, na.rm = TRUE)
  
  # Render Leaflet map
  output$map <- renderLeaflet({
    leaflet(options = leafletOptions(zoomControl = FALSE)) %>%
      addTiles() %>%
      setView(lng = center_lng, lat = center_lat, zoom = 6) %>%
      addPolygons(
        data = texas_boundary,
        color = "black",
        weight = 2,
        fillOpacity = 0
      ) %>%
      addLegend(
        position = "bottomright",
        colors = c("red", "blue"),
        labels = c("KAB", "CO"),
        title = "Severity",
        opacity = 1
      )
  })
  
  # Update map based on cluster selection
  observe({
    filtered <- filteredData()
    leafletProxy("map", data = filtered) %>%
      clearMarkers() %>%
      addCircleMarkers(
        ~Rpt_Longitude, ~Rpt_Latitude, 
        color = ~case_when(
          Sev == "CO" ~ "blue",
          Sev == "KAB" ~ "red",
          TRUE ~ "gray"
        ),
        radius = 5,
        fillOpacity = 0.7,
        layerId = ~UniqueID
      )
  })
  
  # Handle point click
  observeEvent(input$map_marker_click, {
    click <- input$map_marker_click
    lat <- click$lat
    lng <- click$lng
    id <- click$id
    
    # Print lat, lng in console
    print(paste("Latitude:", lat, "Longitude:", lng))
    
    # Get clicked data
    selected_data <- data %>% filter(UniqueID == id)
    
    print(selected_data)
    
    # Prepare popup content
    if (nrow(selected_data) > 0) {
      output$pointDetails <- renderUI({
        if (nrow(selected_data) > 0) {
          HTML(paste0(
            "<div class='card' style='border: 1px solid #ddd; padding: 15px; border-radius: 10px; box-shadow: 2px 2px 10px rgba(0,0,0,0.1);'>",
            "<b>CnF:</b> ", selected_data$CnF, "<br>",
            "<b>Posted Speed Limit:</b> ", selected_data$CSL, "<br>",
            "<b>Weather Condition:</b> ", selected_data$Wth, "<br>",
            "<b>Light Condition:</b> ", selected_data$Lgt, "<br>",
            "<b>Road Type:</b> ", selected_data$RdT, "<br>",
            "<b>Traffic Control Device:</b> ", selected_data$TCD, "<br>",
            "<b>Intersection Related:</b> ", selected_data$Int, "<br>",
            "<b>Severity:</b> ", selected_data$Sev , "<br>",
            
            "</div>")
          )
        }
      })
      
      runjs('$("#infoBox").removeClass("show hide").addClass("show");')
      
      # Show the absolute panel
      runjs("$('#streetViewPanel').fadeIn();")
      
      # Inject JavaScript for Google Street View
      js_code <- sprintf("
      var panorama = new google.maps.StreetViewPanorama(
        document.getElementById('streetView'), {
          position: {lat: %f, lng: %f},
          pov: {heading: 165, pitch: 0},
          zoom: 1
        });
    ", lat, lng)
      
      runjs(js_code)  # Execute JavaScript to update Street View
      
      
      
      # Close Street View Panel when button is clicked
      runjs("
      $('#closeStreetView').click(function() {
        $('#streetViewPanel').fadeOut();
        document.getElementById('arrowSVG').innerHTML = '';
      });
    ")
      
      # Highlight and display popup
      leafletProxy("map") %>%
        clearGroup("highlight") %>%
        addCircleMarkers(
          lng = lng, lat = lat,
          radius = 10, color = "green",
          fillOpacity = 1, group = "highlight",
        )
    }
  })
  
  # Reset button logic
  observeEvent(input$reset, {
    updateSelectInput(session, "cluster", selected = "All")
    updateSelectInput(session, "secondary", selected = names(secondary_choices)[1])
  })
  
  # Extend functionality to handle dynamic table and bar chart
  output$valueTable <- renderTable({
    req(input$secondary)
    selected_data <- filteredData()
    selected_col <- input$secondary
    count_table <- as.data.frame(table(selected_data[[selected_col]]))
    colnames(count_table) <- c("Value", "Count")
    count_table
  })
  
  output$barChart <- renderPlotly({
    req(input$secondary)
    selected_data <- filteredData()
    selected_col <- input$secondary
    count_table <- as.data.frame(table(selected_data[[selected_col]]))
    colnames(count_table) <- c("Value", "Count")
    
    plot_ly(
      data = count_table,
      x = ~Value,
      y = ~Count,
      type = "bar",
      marker = list(color = "#FFCC00")
    ) %>% layout(title = paste("Distribution for", selected_col), xaxis = list(title = "Categories"), yaxis = list(title = "Count"))
  })
  
  
  
  
}

# Run the app
shinyApp(ui, server)
