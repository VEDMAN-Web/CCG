import express from "express";
import cors from "cors";
import config from "./config/config.js";
import path from "path";
import { uploadDir } from "./services/file.upload.service.js";
import connectDB from "./config/db.config.js";
import morgan from "morgan";
import http from "http";
import errorHandler from "./middleware/error-handler.middleware.js";
import router from "./router.js";
import initializeSocket from "./socket/socket.io.js";

const app = express();
const server = http.createServer(app);

app.disable("x-powered-by");

// connect database
connectDB();

// middleware
app.use(morgan("dev"));
app.use(express.json());
app.use("/uploads", express.static(uploadDir, { maxAge: "30d", index: false }));
app.use("/legal", express.static(path.resolve(process.cwd(), "legal"), { extensions: ["html"] }));
app.use(cors({ origin: "*" }));

// Users Routes
app.use("/api/v1/auth", router.authRoute);
app.use("/api/v1/user", router.userRoute);
app.use("/api/v1/card", router.cardRoute);
app.use("/api/v1/card-detect", router.cardDetectRoute);
app.use("/api/v1/collection", router.collectionRoute);
app.use("/api/v1/support", router.supportRoute);
app.use("/api/v1/calculate-card-grade", router.calculateCardGradeRoute);


// Initialize Socket.IO
initializeSocket(server);

// error handler
app.use(errorHandler);

// start server
server.listen(config.port, () => {
  console.log(`Server is running on port http://localhost:${config.port}`);
});

// uncaught exceptions and unhandled rejections
process.on("uncaughtException", function (err) {
  console.error("Uncaught Exception:", err);
});
process.on("unhandledRejection", function (err) {
  console.error("Unhandled Rejection:", err);
});
