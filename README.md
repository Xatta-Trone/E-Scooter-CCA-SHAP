# E-Scooter CCA Tool

This is a Shiny web application for analyzing and visualizing e-scooter data using Cluster Correspondence Analysis (CCA). The application uses a pre-loaded dataset to perform analysis and visualization.

## Features
- Interactive data visualization of e-scooter data
- Built-in dataset analysis
- Custom JavaScript and CSS for enhanced UI

## Project Structure
- `app.R`: Main Shiny app script containing the analysis logic
- `data.csv`: Main dataset used by the application
- `data_sample.csv`: Sample dataset for testing
- `www/`: Static assets
  - `main.js`: Custom JavaScript for UI enhancements
  - `styles.css`: Custom styles for the application
- `rsconnect/`: Configuration files for Shiny deployment

## Getting Started
1. **Install R and Required Packages**
   - Download and install R from [CRAN](https://cran.r-project.org/)
   - Install required packages:
     ```R
     install.packages(c("shiny", "leaflet", "data.table", "plotly", "shinydashboard", "dplyr", "readxl", "sf", "shinyjs"))
     ```
2. **Run the App**
   - Open `app.R` in RStudio or your R console
   - Run:
     ```R
     shiny::runApp()
     ```
3. **Usage**
   - The app loads with pre-configured dataset
   - Explore the interactive visualizations and CCA results

## Local Development
The application uses a local dataset (`data.csv`) for analysis. To modify the data being analyzed, replace the contents of `data.csv` with your own e-scooter data following the same structure.

## License
MIT License

## Contributors
- [Monzurul Islam](https://github.com/xatta-trone)

## Funding
- [AIT Lab, Texas State University](https://ait-lab.vercel.app/)

