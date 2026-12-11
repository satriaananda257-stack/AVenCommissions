import dotenv from "dotenv";
dotenv.config();

import express from "express";
import cors from "cors";

import authRoute from "./routes/auth/auth.route";
import userRoute from "./routes/users/user.route";
import artistRoute from "./routes/artist/artist.route";
import servicesRoute from "./routes/services/services.route";
import commissionsRoute from "./routes/commissions/commissions.route";
import reviewsRoute from "./routes/reviews/reviews.route";
import categoriesRoute from "./routes/categories/categories.route";
import notificationsRoute from "./routes/notifications/notifications.route";

const app = express();
const PORT = Number(process.env.PORT) || 5000;

// Allow all origins — works for local dev, Vercel, and Flutter app
app.use(cors({
    origin: "*",
    credentials: false,
    methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allowedHeaders: ["Content-Type", "Authorization", "X-Tunnel-Skip-Browser-Session"],
}));

app.options(/(.*)/, cors());
app.use(express.json());

app.use("/api/v1/auth", authRoute);
app.use("/api/v1/users", userRoute);
app.use("/api/v1/artists", artistRoute);
app.use("/api/v1/services", servicesRoute);
app.use("/api/v1/commissions", commissionsRoute);
app.use("/api/v1/reviews", reviewsRoute);
app.use("/api/v1/categories", categoriesRoute);
app.use("/api/v1/notifications", notificationsRoute);

app.get("/", (_req, res) => {
    res.send("AVen Commission API");
});

// Local dev
if (process.env.NODE_ENV !== "production") {
    app.listen(PORT, "0.0.0.0", () => {
        console.log(`Server running at http://localhost:${PORT}`);
    });
}

// Vercel serverless export
export default app;
