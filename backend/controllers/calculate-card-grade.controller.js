import { StatusCodes } from "http-status-codes";
import { apiResponse } from "../helper/api-response.helper.js";
import CalculateCardGrade from "../models/calculate-card-grade.model.js";

// const calculateCardGrade = async (req, res) => {
//   try {
//     const { "L/R": lrRaw, "T/B": tbRaw, AI_Grade: aiGrade } = req.body;

//     const [lrLeft, lrRight] = lrRaw.split(",").map(Number);
//     const [tbTop, tbBottom] = tbRaw.split(",").map(Number);

//     const lrRatio = (Math.min(lrLeft, lrRight) / (lrLeft + lrRight)) * 100;
//     const tbRatio = (Math.min(tbTop, tbBottom) / (tbTop + tbBottom)) * 100;

//     // PSA Grading
//     const getPSAGrade = (frontRatio, backRatio) => {
//   if (frontRatio >= 45 && backRatio >= 25) return "10 GEM-MT";
//   if (frontRatio >= 40 && backRatio >= 10) return "9 MINT";
//   if (frontRatio >= 35 && backRatio >= 10) return "8 NM-MT";
//   if (frontRatio >= 30 && backRatio >= 10) return "7 NM";
//   if (frontRatio >= 20 && backRatio >= 10) return "6 EX-MT";
//   if (frontRatio >= 15 && backRatio >= 10) return "5 EX";
//   if (frontRatio >= 15 && backRatio >= 10) return "4 VG-EX";
//   if (frontRatio >= 10 && backRatio >= 10) return "3 VG";
//   if (frontRatio >= 10 && backRatio >= 10) return "2 GOOD";
//   if (frontRatio >= 10 && backRatio >= 10) return "1.5 FR";
//   return "1 PR";
// };

//     // TAG Grading
//     const getTAGGrade = (frontRatio, backRatio) => {
//   if (frontRatio >= 49 && backRatio >= 45.5) return "10.0 TAG PRISTINE";
//   if (frontRatio >= 45 && backRatio >= 35) return "10 GEM MINT";
//   if (frontRatio >= 40 && backRatio >= 25) return "9 MINT";
//   if (frontRatio >= 37.5 && backRatio >= 15) return "8.5 NEAR MINT - MINT+";
//   if (frontRatio >= 35 && backRatio >= 5) return "8 NEAR MINT - MINT";
//   if (frontRatio >= 32.5 && backRatio >= 5) return "7.5 NEAR MINT+";
//   if (frontRatio >= 30 && backRatio >= 5) return "7 NEAR MINT";
//   if (frontRatio >= 27.5 && backRatio >= 5) return "6.5 EXCELLENT - MINT+";
//   if (frontRatio >= 25 && backRatio >= 5) return "6 EXCELLENT - MINT";
//   if (frontRatio >= 22.5 && backRatio >= 5) return "5.5 EXCELLENT+";
//   if (frontRatio >= 20 && backRatio >= 5) return "5 EXCELLENT";
//   if (frontRatio >= 17.5 && backRatio >= 5) return "4.5 VERY GOOD - EXCELLENT+";
//   if (frontRatio >= 15 && backRatio >= 5) return "4 VERY GOOD - EXCELLENT";
//   if (frontRatio >= 12.5 && backRatio >= 5) return "3.5 VERY GOOD+";
//   if (frontRatio >= 10 && backRatio >= 5) return "3 VERY GOOD";
//   if (frontRatio >= 7.5 && backRatio >= 5) return "2.5 GOOD+";
//   if (frontRatio >= 5 && backRatio >= 5) return "2 GOOD";
//   if (frontRatio >= 1.67 && backRatio >= 1.67) return "1.5 FAIR";
//   return "1 POOR";
// };


//     // CGC Grading
//     const getCGCGrade = (frontRatio, backRatio) => {
//   if (frontRatio === 50 && backRatio >= 50) return "10 Pristine";
//   if (frontRatio >= 45 && backRatio >= 25) return "10 Gem Mint";
//   if (frontRatio >= 40 && backRatio >= 10) return "9 Mint";
//   if (frontRatio >= 35 && backRatio >= 10) return "8 NM/Mint";
//   if (frontRatio >= 30 && backRatio >= 10) return "7 Near Mint";
//   if (frontRatio >= 25 && backRatio >= 10) return "6 Ex/NM";
//   if (frontRatio >= 15 && backRatio >= 10) return "4.5 VG/Ex+";
//   if (frontRatio >= 10 && backRatio >= 10) return "3.5 Very Good+";
//   if (frontRatio >= 5 && backRatio >= 5) return "2.5 Good+";
//   if (frontRatio >= 3 && backRatio >= 3) return "2 Good";
//   if (frontRatio >= 1.5 && backRatio >= 1.5) return "1.5 Fair";
//   return "1 Poor";
// };

// const getSGCGrade = (frontRatio, backRatio) => {
//   if (frontRatio === 50 && backRatio >= 50) return "10 PRI - Pristine";
//   if (frontRatio >= 47 && backRatio >= 45) return "10 GM - GEM";
//   if (frontRatio >= 45 && backRatio >= 35) return "9.5 MINT+ - Mint Plus";
//   if (frontRatio >= 40 && backRatio >= 25) return "9 MINT - Mint";
//   if (frontRatio >= 37 && backRatio >= 20) return "8.5 NM/MT+ - Near Mint/Mint+";
//   if (frontRatio >= 35 && backRatio >= 15) return "8 NM/MT - Near Mint/Mint";
//   if (frontRatio >= 32 && backRatio >= 10) return "7.5 NRMT+ - Near Mint+";
//   if (frontRatio >= 30 && backRatio >= 10) return "7 NRMT - Near Mint";
//   if (frontRatio >= 27.5 && backRatio >= 10) return "6.5 EX/NM+ - Excellent/Near Mint+";
//   if (frontRatio >= 25 && backRatio >= 10) return "6 EX/NM - Excellent/Near Mint";
//   if (frontRatio >= 22.5 && backRatio >= 10) return "5.5 EX+ - Excellent+";
//   if (frontRatio >= 20 && backRatio >= 10) return "5 EX - Excellent";
//   if (frontRatio >= 17.5 && backRatio >= 10) return "4.5 VG/EX+ - Very Good/Excellent+";
//   if (frontRatio >= 15 && backRatio >= 10) return "4 VG/EX - Very Good/Excellent";
//   if (frontRatio >= 12.5 && backRatio >= 10) return "3.5 VG+ - Very Good+";
//   if (frontRatio >= 10 && backRatio >= 10) return "3 VG - Very Good";
//   if (frontRatio >= 7.5 && backRatio >= 5) return "2.5 GD+ - Good+";
//   if (frontRatio >= 5 && backRatio >= 5) return "2 GD - Good";
//   if (frontRatio >= 2 && backRatio >= 2) return "1.5 FR - Fair";
//   return "1 PR - Poor";
// };

// const getBeckettGrade = (frontRatio, backRatio) => {
//   if (frontRatio >= 50 && backRatio >= 50) return "10 BGS 10 - Pristine";
//   if (frontRatio >= 47 && backRatio >= 45) return "9.5 GEM MINT - Gem Mint";
//   if (frontRatio >= 45 && backRatio >= 35) return "9 MINT - Mint";
//   if (frontRatio >= 40 && backRatio >= 25) return "8.5 NM-MT+ - Near Mint-Mint+";
//   if (frontRatio >= 37.5 && backRatio >= 20) return "8 NM-MT - Near Mint-Mint";
//   if (frontRatio >= 35 && backRatio >= 15) return "7.5 NRMT+ - Near Mint+";
//   if (frontRatio >= 32.5 && backRatio >= 15) return "7 NRMT - Near Mint";
//   if (frontRatio >= 30 && backRatio >= 10) return "6.5 EX/NM+ - Excellent/Near Mint+";
//   if (frontRatio >= 27.5 && backRatio >= 10) return "6 EX/NM - Excellent/Near Mint";
//   if (frontRatio >= 25 && backRatio >= 10) return "5.5 EX+ - Excellent+";
//   if (frontRatio >= 22.5 && backRatio >= 10) return "5 EX - Excellent";
//   if (frontRatio >= 20 && backRatio >= 10) return "4.5 VG/EX+ - Very Good/Excellent+";
//   if (frontRatio >= 17.5 && backRatio >= 10) return "4 VG/EX - Very Good/Excellent";
//   if (frontRatio >= 15 && backRatio >= 10) return "3.5 VG+ - Very Good+";
//   if (frontRatio >= 12.5 && backRatio >= 10) return "3 VG - Very Good";
//   if (frontRatio >= 10 && backRatio >= 10) return "2.5 GD+ - Good+";
//   if (frontRatio >= 7.5 && backRatio >= 5) return "2 GD - Good";
//   if (frontRatio >= 5 && backRatio >= 5) return "1.5 FR - Fair";
//   return "1 PR - Poor";
// };




//     const psaGrade = getPSAGrade(lrRatio, tbRatio);
//     const tagGrade = getTAGGrade(lrRatio, tbRatio);
//     const cgcGrade = getCGCGrade(lrRatio, tbRatio);

//     let is_ai_grad_validate = null;
//     if (aiGrade !== undefined && aiGrade !== null) {
//       const grades = [psaGrade, tagGrade, cgcGrade];
//       const minGrade = Math.min(...grades);
//       const maxGrade = Math.max(...grades);
//       const ai =
//         aiGrade !== undefined && aiGrade !== null ? parseFloat(aiGrade) : null;
//       const diffLow = Math.abs(ai - minGrade);
//       const diffHigh = Math.abs(ai - maxGrade);
//       is_ai_grad_validate = diffLow < 2 && diffHigh < 2;
//     }

//     await CalculateCardGrade.create({
//       userId: req.user?.id,
//       input: {
//         lr: lrRaw,
//         tb: tbRaw,
//         aiGrade: aiGrade ?? null,
//       },
//       output: {
//         PSA: psaGrade,
//         TAG: tagGrade,
//         CGC: cgcGrade,
//         aiGrade: aiGrade ?? null,
//         isAiGradeValidate: is_ai_grad_validate,
//       },
//     });

//     return apiResponse({
//       res,
//       statusCode: StatusCodes.OK,
//       status: true,
//       message: "Grade calculated successfully",
//       data: {
//         PSA: psaGrade,
//         TAG: tagGrade,
//         CGC: cgcGrade,
//         AI_Grade: aiGrade ?? null,
//         is_ai_grad_validate,
//       },
//     });
//   } catch (err) {
//     return apiResponse({
//       res,
//       statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
//       status: false,
//       message: "Internal server error",
//       data: null,
//     });
//   }
// };


const calculateCardGrade = async (req, res) => {
  try {
    const { "L/R": lrRaw, "T/B": tbRaw, AI_Grade: aiGrade } = req.body;

    const [lrLeft, lrRight] = lrRaw.split(",").map(Number);
    const [tbTop, tbBottom] = tbRaw.split(",").map(Number);

    const lrRatio = (Math.min(lrLeft, lrRight) / (lrLeft + lrRight)) * 100;
    const tbRatio = (Math.min(tbTop, tbBottom) / (tbTop + tbBottom)) * 100;

    // Grading Functions
    const getPSAGrade = (frontRatio, backRatio) => {
      if (frontRatio >= 45 && backRatio >= 25) return "10 GEM-MT";
      if (frontRatio >= 40 && backRatio >= 10) return "9 MINT";
      if (frontRatio >= 35 && backRatio >= 10) return "8 NM-MT";
      if (frontRatio >= 30 && backRatio >= 10) return "7 NM";
      if (frontRatio >= 25 && backRatio >= 10) return "6 EX-MT";
      if (frontRatio >= 20 && backRatio >= 10) return "5 EX";
      if (frontRatio >= 15 && backRatio >= 10) return "4 VG-EX";
      if (frontRatio >= 10 && backRatio >= 10) return "3 VG";
      if (frontRatio >= 8 && backRatio >= 10) return "2 GOOD";
      if (frontRatio >= 5 && backRatio >= 10) return "1.5 FR";
      return "1 PR";
    };

    const getTAGGrade = (frontRatio, backRatio) => {
      if (frontRatio >= 49 && backRatio >= 45.5) return "10.0 TAG PRISTINE";
      if (frontRatio >= 45 && backRatio >= 35) return "10 GEM MINT";
      if (frontRatio >= 40 && backRatio >= 25) return "9 MINT";
      if (frontRatio >= 37.5 && backRatio >= 15) return "8.5 NEAR MINT - MINT+";
      if (frontRatio >= 35 && backRatio >= 5) return "8 NEAR MINT - MINT";
      if (frontRatio >= 32.5 && backRatio >= 5) return "7.5 NEAR MINT+";
      if (frontRatio >= 30 && backRatio >= 5) return "7 NEAR MINT";
      if (frontRatio >= 27.5 && backRatio >= 5) return "6.5 EXCELLENT - MINT+";
      if (frontRatio >= 25 && backRatio >= 5) return "6 EXCELLENT - MINT";
      if (frontRatio >= 22.5 && backRatio >= 5) return "5.5 EXCELLENT+";
      if (frontRatio >= 20 && backRatio >= 5) return "5 EXCELLENT";
      if (frontRatio >= 17.5 && backRatio >= 5) return "4.5 VERY GOOD - EXCELLENT+";
      if (frontRatio >= 15 && backRatio >= 5) return "4 VERY GOOD - EXCELLENT";
      if (frontRatio >= 12.5 && backRatio >= 5) return "3.5 VERY GOOD+";
      if (frontRatio >= 10 && backRatio >= 5) return "3 VERY GOOD";
      if (frontRatio >= 7.5 && backRatio >= 5) return "2.5 GOOD+";
      if (frontRatio >= 5 && backRatio >= 5) return "2 GOOD";
      if (frontRatio >= 1.67 && backRatio >= 1.67) return "1.5 FAIR";
      return "1 POOR";
    };

    const getCGCGrade = (frontRatio, backRatio) => {
      if (frontRatio === 50 && backRatio >= 50) return "10 Pristine";
      if (frontRatio >= 45 && backRatio >= 25) return "10 Gem Mint";
      if (frontRatio >= 40 && backRatio >= 10) return "9 Mint";
      if (frontRatio >= 35 && backRatio >= 10) return "8 NM/Mint";
      if (frontRatio >= 30 && backRatio >= 10) return "7 Near Mint";
      if (frontRatio >= 25 && backRatio >= 10) return "6 Ex/NM";
      if (frontRatio >= 15 && backRatio >= 10) return "4.5 VG/Ex+";
      if (frontRatio >= 10 && backRatio >= 10) return "3.5 Very Good+";
      if (frontRatio >= 5 && backRatio >= 5) return "2.5 Good+";
      if (frontRatio >= 3 && backRatio >= 3) return "2 Good";
      if (frontRatio >= 1.5 && backRatio >= 1.5) return "1.5 Fair";
      return "1 Poor";
    };

    const getSGCGrade = (frontRatio, backRatio) => {
      if (frontRatio === 50 && backRatio >= 50) return "10 PRI - Pristine";
      if (frontRatio >= 47 && backRatio >= 45) return "10 GM - GEM";
      if (frontRatio >= 45 && backRatio >= 35) return "9.5 MINT+ - Mint Plus";
      if (frontRatio >= 40 && backRatio >= 25) return "9 MINT - Mint";
      if (frontRatio >= 37 && backRatio >= 20) return "8.5 NM/MT+ - Near Mint/Mint+";
      if (frontRatio >= 35 && backRatio >= 15) return "8 NM/MT - Near Mint/Mint";
      if (frontRatio >= 32 && backRatio >= 10) return "7.5 NRMT+ - Near Mint+";
      if (frontRatio >= 30 && backRatio >= 10) return "7 NRMT - Near Mint";
      if (frontRatio >= 27.5 && backRatio >= 10) return "6.5 EX/NM+ - Excellent/Near Mint+";
      if (frontRatio >= 25 && backRatio >= 10) return "6 EX/NM - Excellent/Near Mint";
      if (frontRatio >= 22.5 && backRatio >= 10) return "5.5 EX+ - Excellent+";
      if (frontRatio >= 20 && backRatio >= 10) return "5 EX - Excellent";
      if (frontRatio >= 17.5 && backRatio >= 10) return "4.5 VG/EX+ - Very Good/Excellent+";
      if (frontRatio >= 15 && backRatio >= 10) return "4 VG/EX - Very Good/Excellent";
      if (frontRatio >= 12.5 && backRatio >= 10) return "3.5 VG+ - Very Good+";
      if (frontRatio >= 10 && backRatio >= 10) return "3 VG - Very Good";
      if (frontRatio >= 7.5 && backRatio >= 5) return "2.5 GD+ - Good+";
      if (frontRatio >= 5 && backRatio >= 5) return "2 GD - Good";
      if (frontRatio >= 2 && backRatio >= 2) return "1.5 FR - Fair";
      return "1 PR - Poor";
    };

    const getBeckettGrade = (frontRatio, backRatio) => {
      if (frontRatio >= 50 && backRatio >= 50) return "10 BGS 10 - Pristine";
      if (frontRatio >= 47 && backRatio >= 45) return "9.5 GEM MINT - Gem Mint";
      if (frontRatio >= 45 && backRatio >= 35) return "9 MINT - Mint";
      if (frontRatio >= 40 && backRatio >= 25) return "8.5 NM-MT+ - Near Mint-Mint+";
      if (frontRatio >= 37.5 && backRatio >= 20) return "8 NM-MT - Near Mint-Mint";
      if (frontRatio >= 35 && backRatio >= 15) return "7.5 NRMT+ - Near Mint+";
      if (frontRatio >= 32.5 && backRatio >= 15) return "7 NRMT - Near Mint";
      if (frontRatio >= 30 && backRatio >= 10) return "6.5 EX/NM+ - Excellent/Near Mint+";
      if (frontRatio >= 27.5 && backRatio >= 10) return "6 EX/NM - Excellent/Near Mint";
      if (frontRatio >= 25 && backRatio >= 10) return "5.5 EX+ - Excellent+";
      if (frontRatio >= 22.5 && backRatio >= 10) return "5 EX - Excellent";
      if (frontRatio >= 20 && backRatio >= 10) return "4.5 VG/EX+ - Very Good/Excellent+";
      if (frontRatio >= 17.5 && backRatio >= 10) return "4 VG/EX - Very Good/Excellent";
      if (frontRatio >= 15 && backRatio >= 10) return "3.5 VG+ - Very Good+";
      if (frontRatio >= 12.5 && backRatio >= 10) return "3 VG - Very Good";
      if (frontRatio >= 10 && backRatio >= 10) return "2.5 GD+ - Good+";
      if (frontRatio >= 7.5 && backRatio >= 5) return "2 GD - Good";
      if (frontRatio >= 5 && backRatio >= 5) return "1.5 FR - Fair";
      return "1 PR - Poor";
    };

    // Get Grades
    const psaGrade = getPSAGrade(lrRatio, tbRatio);
    const tagGrade = getTAGGrade(lrRatio, tbRatio);
    const cgcGrade = getCGCGrade(lrRatio, tbRatio);
    const sgcGrade = getSGCGrade(lrRatio, tbRatio);
    const beckettGrade = getBeckettGrade(lrRatio, tbRatio);

    // Extract numeric part for validation
    const numeric = grade => parseFloat(grade.split(" ")[0]) || 0;

    let is_ai_grad_validate = null;
    if (aiGrade !== undefined && aiGrade !== null) {
      const grades = [psaGrade, tagGrade, cgcGrade, sgcGrade, beckettGrade].map(numeric);
      const ai = parseFloat(aiGrade);
      const minGrade = Math.min(...grades);
      const maxGrade = Math.max(...grades);
      const diffLow = Math.abs(ai - minGrade);
      const diffHigh = Math.abs(ai - maxGrade);
      is_ai_grad_validate = diffLow < 2 && diffHigh < 2;
    }

    // Store in DB (signed-in users only; guests just get the result)
    if (req.user?.id) await CalculateCardGrade.create({
      userId: req.user?.id,
      input: { lr: lrRaw, tb: tbRaw, aiGrade: aiGrade ?? null },
      output: {
        PSA: psaGrade,
        TAG: tagGrade,
        CGC: cgcGrade,
        SGC: sgcGrade,
        Beckett: beckettGrade,
        aiGrade: aiGrade ?? null,
        isAiGradeValidate: is_ai_grad_validate,
      },
    });

    return apiResponse({
      res,
      statusCode: StatusCodes.OK,
      status: true,
      message: "Grade calculated successfully",
      data: {
        PSA: psaGrade,
        TAG: tagGrade,
        CGC: cgcGrade,
        SGC: sgcGrade,
        Beckett: beckettGrade,
        AI_Grade: aiGrade ?? null,
        is_ai_grad_validate,
      },
    });
  } catch (err) {
    return apiResponse({
      res,
      statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
      status: false,
      message: "Internal server error",
      data: null,
    });
  }
};

export const getCardGradesCheckHistory = async (req, res) => {
  try {
    const userId = req.user?.id;

    const { page = 1, limit = 10, search = "", startDate, endDate } = req.query;

    const query = { userId };

    if (search) {
      const searchNumber = parseFloat(search);
      if (!isNaN(searchNumber)) {
        query.$or = [
          { "output.PSA": searchNumber },
          { "output.TAG": searchNumber },
          { "output.CGC": searchNumber },
          { "output.aiGrade": searchNumber },
        ];
      }
    }

    if (startDate || endDate) {
      query.createdAt = {};
      if (startDate) {
        query.createdAt.$gte = new Date(startDate);
      }
      if (endDate) {
        const end = new Date(endDate);
        end.setHours(23, 59, 59, 999);
        query.createdAt.$lte = end;
      }
    }

    const skip = (parseInt(page) - 1) * parseInt(limit);

    const [data, total] = await Promise.all([
      CalculateCardGrade.find(query)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(parseInt(limit)),
      CalculateCardGrade.countDocuments(query),
    ]);

    return res.status(StatusCodes.OK).json({
      message: "Card grading history fetched successfully",
      status: true,
      data,
      total,
      page: parseInt(page),
      totalPages: Math.ceil(total / limit),
    });
  } catch (err) {
    return apiResponse({
      res,
      statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
      status: false,
      message: "Internal server error",
      data: null,
    });
  }
};

export default {
  calculateCardGrade,
  getCardGradesCheckHistory,
};
