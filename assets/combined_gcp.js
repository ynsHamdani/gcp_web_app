/* One combined GCP layer: own points stay selectable; peer points are view-only. */
(function () {
    window.combinedGcp = window.combinedGcp || {};
    window.combinedGcp.handlers = Object.assign({}, window.combinedGcp.handlers || {}, {
        pointToLayer: function (feature, latlng, context) {
            const properties = (feature && feature.properties) || {};
            const hideout = (context && context.hideout) || {};
            const isPeer = properties.ownership === "other" || properties.read_only === true;

            if (isPeer) {
                return L.circleMarker(latlng, {
                    radius: 6,
                    color: "#92400e",
                    weight: 1.5,
                    fillColor: "#f59e0b",
                    fillOpacity: 0.9,
                    interactive: false,
                    bubblingMouseEvents: false
                });
            }

            const selected = String(hideout.selected_gcp_id || "") === String(properties.gcp_id || "");
            const collectionActive = Boolean(hideout.collection_active);
            return L.circleMarker(latlng, {
                radius: selected ? 9 : 6,
                color: selected ? "#991b1b" : "#1d4ed8",
                weight: selected ? 3 : 1.5,
                fillColor: selected ? "#ef4444" : "#3b82f6",
                fillOpacity: 0.9,
                interactive: !collectionActive,
                bubblingMouseEvents: !collectionActive
            });
        },

        onEachFeature: function (feature, layer) {
            const properties = (feature && feature.properties) || {};
            // Never expose a tooltip or identifying metadata for peer GCPs.
            if (properties.ownership === "mine" && properties.gcp_id) {
                layer.bindTooltip(String(properties.gcp_id), {
                    sticky: true,
                    direction: "top"
                });
            }
        }
    });
})();
