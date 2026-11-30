package studyspot;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

@RestController
class JeepneyController {
    private final JdbcClient db;
    private final ObjectMapper mapper;
    JeepneyController(JdbcClient db, ObjectMapper mapper) { this.db = db; this.mapper = mapper; }

    record Stop(String name, int index) {}
    record Route(long id, String name, String signboard, String direction, List<List<Double>> path,
                 List<Stop> stops, String source, String verified) {}
    record Leg(String mode, String instruction, List<List<Double>> points, String verification) {}
    record Journey(List<Leg> legs, int rides, double walking) {}

    @GetMapping("/api/jeepney/journey")
    Map<String, Object> journey(@RequestParam double fromLat, @RequestParam double fromLon,
                               @RequestParam double toLat, @RequestParam double toLon) {
        if (!valid(fromLat, fromLon) || !valid(toLat, toLon))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Choose valid start and destination coordinates.");
        // Initial supported service area is Batangas City, not the whole province.
        if (!inCity(fromLat, fromLon) || !inCity(toLat, toLon)) return unavailable("Jeepney guidance currently covers verified routes in Batangas City only.");
        var routes = db.sql("select id,name,signboard,direction,path::text,stops::text,source_url,verified_on::text from studyspot.jeepney_routes where published and verified_on is not null order by id limit 100")
            .query((rs, row) -> {
                try {
                    return new Route(rs.getLong(1), rs.getString(2), rs.getString(3), rs.getString(4),
                        mapper.readValue(rs.getString(5), new TypeReference<List<List<Double>>>() {}),
                        mapper.readValue(rs.getString(6), new TypeReference<List<Stop>>() {}), rs.getString(7), rs.getString(8));
                } catch (Exception error) { throw new IllegalStateException("Invalid verified jeepney route data", error); }
            }).list();
        if (routes.isEmpty()) return unavailable("Batangas City jeepney routes are being verified. No street paths and boarding directions are published yet. Choose Walk or Car for now.");
        var results = new ArrayList<Journey>();
        search(routes, List.of(fromLon, fromLat), List.of(toLon, toLat), new ArrayList<>(), new HashSet<>(), 0, 0, results);
        return results.stream().min(Comparator.comparingInt(Journey::rides).thenComparingDouble(Journey::walking))
            .<Map<String,Object>>map(result -> Map.of("available", true, "legs", result.legs(), "transfers", result.rides()-1,
                "walkingDistance", result.walking(), "coverage", "Batangas City"))
            .orElseGet(() -> unavailable("No verified jeepney journey connects these points within the supported walking distance and two transfers."));
    }

    private void search(List<Route> routes, List<Double> start, List<Double> end, List<Leg> legs,
                        Set<Long> used, int rides, double walking, List<Journey> results) {
        if (rides >= 3 || results.size() >= 1000) return;
        for (var route : routes) {
            if (used.contains(route.id()) || !validRoute(route)) continue;
            for (int board = 0; board < route.stops().size()-1; board++) {
                var boarding = route.stops().get(board);
                var boardPoint = route.path().get(boarding.index());
                double access = meters(start, boardPoint);
                if (access > (rides == 0 ? 800 : 400)) continue;
                for (int exit = board+1; exit < route.stops().size(); exit++) {
                    var alighting = route.stops().get(exit);
                    var exitPoint = route.path().get(alighting.index());
                    var next = new ArrayList<>(legs);
                    // Walking connectors are explicit straight-line previews pending a mapped foot route.
                    next.add(new Leg("walk", "Walk to " + boarding.name() + " (connector preview; follow accessible paths)",
                        List.of(start, boardPoint), "Straight-line connector"));
                    next.add(new Leg("jeepney", "Take " + route.signboard() + " toward " + route.direction() + ". Board at " + boarding.name() + "; alight at " + alighting.name() + ".",
                        route.path().subList(boarding.index(), alighting.index()+1), "Verified " + route.verified() + " · " + route.source()));
                    double finalWalk = meters(exitPoint, end);
                    if (finalWalk <= 800) {
                        var finished = new ArrayList<>(next);
                        finished.add(new Leg("walk", "Walk from " + alighting.name() + " to the destination (connector preview)", List.of(exitPoint, end), "Straight-line connector"));
                        results.add(new Journey(finished, rides+1, walking+access+finalWalk));
                    }
                    var visited = new HashSet<>(used);
                    visited.add(route.id());
                    search(routes, exitPoint, end, next, visited, rides+1, walking+access, results);
                }
            }
        }
    }
    private static boolean validRoute(Route route) {
        if (route.path().size()<2 || route.stops().size()<2 || route.stops().size()>100) return false;
        int previous=-1;
        for (var stop : route.stops()) {
            if (stop.index()<=previous || stop.index()>=route.path().size() || stop.name()==null || stop.name().isBlank()) return false;
            previous=stop.index();
        }
        return route.path().stream().allMatch(p -> p.size()==2 && valid(p.get(1),p.get(0)));
    }
    private static boolean inCity(double lat, double lon) { return lat>=13.53 && lat<=13.90 && lon>=120.95 && lon<=121.20; }
    private static boolean valid(double lat, double lon) { return Double.isFinite(lat) && Double.isFinite(lon) && Math.abs(lat)<=85.05112878 && Math.abs(lon)<=180; }
    private static double meters(List<Double> a, List<Double> b) {
        double dLat=Math.toRadians(b.get(1)-a.get(1)), dLon=Math.toRadians(b.get(0)-a.get(0));
        double h=Math.pow(Math.sin(dLat/2),2)+Math.cos(Math.toRadians(a.get(1)))*Math.cos(Math.toRadians(b.get(1)))*Math.pow(Math.sin(dLon/2),2);
        return 6371000*2*Math.atan2(Math.sqrt(Math.min(1,h)),Math.sqrt(Math.max(0,1-h)));
    }
    private static Map<String,Object> unavailable(String message) { return Map.of("available",false,"message",message,"legs",List.of()); }
}
