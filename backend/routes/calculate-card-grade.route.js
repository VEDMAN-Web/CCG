import validate from "../middleware/validate.middleware.js";
import { verifyToken, optionalToken } from "../middleware/verify-token.middleware.js";
import calculateCardGradeController from "../controllers/calculate-card-grade.controller.js";
import calculateCardGradeValidation from "../validations/calculate-card-grade.validation.js";
import express from "express";

const route = express.Router();

route.post(
  "/check",
  optionalToken,
  validate(calculateCardGradeValidation.calculateCardGradeValidation),
  calculateCardGradeController.calculateCardGrade
);

route.get(
  "/history",
  verifyToken,
  calculateCardGradeController.getCardGradesCheckHistory
);

export default route;
