import { apiResponse } from "../helper/api-response.helper.js";
import { StatusCodes } from "http-status-codes";
import helper from "../helper/common.helper.js";
import userService from "../services/user.service.js";

export const verifyToken = async (req, res, next) => {
  try {
    const authHeader = req.headers["authorization"];
    const token = authHeader && authHeader.split(" ")[1];

    if (!token) {
      return apiResponse({
        res,
        statusCode: StatusCodes.UNAUTHORIZED,
        message: "Authorization token is required",
      });
    }

    const { userId } = await helper.verifyToken(token);

    if (!userId) {
      return apiResponse({
        res,
        statusCode: StatusCodes.UNAUTHORIZED,
        error: "Authorization token is expired or invalid",
      });
    }

    const user = await userService.findById(userId);

    if (!user?.isVerified) {
      return apiResponse({
        res,
        statusCode: StatusCodes.UNAUTHORIZED,
        message: "Please verify your email",
      });
    }

    req.user = user;

    next();
  } catch (error) {
    return apiResponse({
      res,
      statusCode: StatusCodes.UNAUTHORIZED,
      message: "Authorization token is expired or invalid",
    });
  }
};

// CCG: lets guests (no token) through so they can see grade estimates before
// signing up. If a token is sent, it is checked the same way as verifyToken.
export const optionalToken = async (req, res, next) => {
  const authHeader = req.headers["authorization"];
  const token = authHeader && authHeader.split(" ")[1];
  if (!token || token === "null" || token === "undefined") return next();
  return verifyToken(req, res, next);
};
