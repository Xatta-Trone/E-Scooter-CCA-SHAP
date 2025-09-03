
// Show and hide the info box using Shiny custom messages
Shiny.addCustomMessageHandler('showBox', function (message) {
  $("#infoBox").removeClass("hide").addClass("show");
});

Shiny.addCustomMessageHandler('hideBox', function (message) {
  $("#infoBox").removeClass("show").addClass("hide");
});

// Close button behavior
$(document).on('click', '#infoBox .close-btn', function () {
  Shiny.setInputValue('closeInfoBox', true, { priority: 'event' });
});




$(document).ready(function () {
  $("#infoBox").draggable(); // Use jQuery UI to make it draggable
  // Make the Street View panel draggable
  $("#streetViewPanel").draggable();

  // Disable dragging when interacting with Google Street View
  $("#streetView")
    .on("mouseenter", function () {
      $("#streetViewPanel").draggable("disable"); // Disable dragging when mouse enters iframe
    })
    .on("mouseleave", function () {
      $("#streetViewPanel").draggable("enable"); // Enable dragging when mouse leaves iframe
    });
});


$(document).ready(function () {
  $("#map").on("click", function (e) {
    // Clear previous arrows
    $("#arrowSVG").empty();

    // Get click position relative to the map
    var mapOffset = $(this).offset();
    var clickX = e.pageX - mapOffset.left;
    var clickY = e.pageY - mapOffset.top;

    // Get BOTTOM CENTER of the Street View panel relative to map
    var $panel = $("#streetViewPanel");
    var panelOffset = $panel.offset();
    var panelWidth = $panel.outerWidth();
    var panelHeight = $panel.outerHeight();

    var targetX = panelOffset.left + panelWidth / 2 - mapOffset.left;
    var targetY = panelOffset.top + panelHeight - mapOffset.top - 5; // 10px offset up

    // Add SVG arrow
    var svg = $("#arrowSVG");
    var defs =
      '<defs><marker id="arrowhead" markerWidth="10" markerHeight="7" refX="0" refY="3.5" orient="auto">' +
      '<polygon points="0 0, 10 3.5, 0 7" fill="red"/></marker></defs>';
    svg.html(defs); // Clear and add defs

    var arrow = document.createElementNS("http://www.w3.org/2000/svg", "line");
    $(arrow).attr({
      x1: clickX,
      y1: clickY,
      x2: targetX,
      y2: targetY,
      stroke: "red",
      "stroke-width": 2,
      "marker-end": "url(#arrowhead)",
    });
    svg.append(arrow);
  });

  // Clear arrow when closing the panel
  $("#closeStreetView").on("click", function () {
    $("#streetViewPanel").fadeOut();
    $("#arrowSVG").empty();
  });
});


