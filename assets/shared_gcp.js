/* Anonymous, read-only shared GCP grid aggregates. Every marker shows its count. */
(function () {
    window.sharedGcp = window.sharedGcp || {};
    window.sharedGcp.handlers = Object.assign({}, window.sharedGcp.handlers || {}, {
        pointToLayer: function (feature, latlng) {
            const props = (feature && feature.properties) || {};
            const rawCount = Number(props.point_count || 1);
            const count = Number.isFinite(rawCount) ? Math.max(1, Math.floor(rawCount)) : 1;
            const size = count === 1
                ? 18
                : Math.min(48, Math.max(24, 22 + Math.ceil(Math.log10(count + 1) * 7)));
            const fontSize = count >= 100000 ? 8 : (count >= 10000 ? 9 : 11);
            const icon = L.divIcon({
                className: "shared-gcp-count-icon",
                html: "<span style=\"font-size:" + fontSize + "px\">" + String(count) + "</span>",
                iconSize: [size, size],
                iconAnchor: [size / 2, size / 2]
            });
            return L.marker(latlng, {
                icon: icon,
                interactive: false,
                keyboard: false,
                riseOnHover: false
            });
        }
    });
})();
